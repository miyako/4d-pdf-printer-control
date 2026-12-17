#!/usr/bin/env python3
"""Opt-in native Windows x64 4D PDF print probe; this submits a real print job."""
import argparse
import ctypes
from ctypes import wintypes
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import struct
import subprocess
import sys
import time
import uuid

from build_provenance import verify
from test_4d import _no_symlinks, _read_json


PRINTER_NAME = "Generic Print to PDF (Silent)"
MIN_WINDOWS_BUILD = 26100
PROCESSOR_ARCHITECTURE_AMD64 = 9
IMAGE_FILE_MACHINE_AMD64 = 0x8664
MAX_HOST_SECONDS = 720
POLL_SECONDS = 0.1


class _SystemInfoUnion(ctypes.Union):
    _fields_ = [("dwOemId", wintypes.DWORD),
                ("wProcessorArchitecture", wintypes.WORD),
                ("wReserved", wintypes.WORD)]


class _SystemInfo(ctypes.Structure):
    _anonymous_ = ("union",)
    _fields_ = [
        ("union", _SystemInfoUnion),
        ("dwPageSize", wintypes.DWORD),
        ("lpMinimumApplicationAddress", wintypes.LPVOID),
        ("lpMaximumApplicationAddress", wintypes.LPVOID),
        ("dwActiveProcessorMask", ctypes.c_size_t),
        ("dwNumberOfProcessors", wintypes.DWORD),
        ("dwProcessorType", wintypes.DWORD),
        ("dwAllocationGranularity", wintypes.DWORD),
        ("wProcessorLevel", wintypes.WORD),
        ("wProcessorRevision", wintypes.WORD),
    ]


class _SystemTime(ctypes.Structure):
    _fields_ = [(name, wintypes.WORD) for name in (
        "wYear", "wMonth", "wDayOfWeek", "wDay", "wHour", "wMinute",
        "wSecond", "wMilliseconds")]


class _JobInfo1(ctypes.Structure):
    _fields_ = [
        ("JobId", wintypes.DWORD),
        ("pPrinterName", wintypes.LPWSTR),
        ("pMachineName", wintypes.LPWSTR),
        ("pUserName", wintypes.LPWSTR),
        ("pDocument", wintypes.LPWSTR),
        ("pDatatype", wintypes.LPWSTR),
        ("pStatus", wintypes.LPWSTR),
        ("Status", wintypes.DWORD),
        ("Priority", wintypes.DWORD),
        ("Position", wintypes.DWORD),
        ("TotalPages", wintypes.DWORD),
        ("PagesPrinted", wintypes.DWORD),
        ("Submitted", _SystemTime),
    ]


def _runtime_profile():
    if sys.platform != "win32":
        return {"platform": sys.platform}
    version = sys.getwindowsversion()
    system_info = _SystemInfo()
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    kernel32.GetNativeSystemInfo.argtypes = [ctypes.POINTER(_SystemInfo)]
    kernel32.GetNativeSystemInfo.restype = None
    kernel32.GetNativeSystemInfo(ctypes.byref(system_info))
    return {
        "platform": sys.platform,
        "machine": platform.machine().lower(),
        "pointer_size": struct.calcsize("P"),
        "native_arch": system_info.wProcessorArchitecture,
        "build": version.build,
    }


def _pe_machine(path):
    with Path(path).open("rb") as executable:
        if executable.read(2) != b"MZ":
            raise ValueError("tool4d must be a Windows PE executable")
        executable.seek(0x3C)
        offset = struct.unpack("<I", executable.read(4))[0]
        executable.seek(offset)
        if executable.read(4) != b"PE\0\0":
            raise ValueError("tool4d has an invalid PE header")
        machine = executable.read(2)
    if len(machine) != 2:
        raise ValueError("tool4d has a truncated PE header")
    return struct.unpack("<H", machine)[0]


def _sha256(path):
    digest = hashlib.sha256()
    with Path(path).open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def _regular_file(path, label):
    path = Path(path).absolute()
    _no_symlinks(path, recursive=False)
    if not path.is_file():
        raise ValueError(label + " must be an existing regular file")
    return path


def _validate_output(output):
    output = Path(output)
    if not output.is_absolute() or output.suffix.lower() != ".pdf":
        raise ValueError("output must be an absolute .pdf path")
    output = output.absolute()
    _no_symlinks(output.parent, recursive=False)
    if not output.parent.is_dir():
        raise ValueError("output directory must already exist")
    _no_symlinks(output, recursive=False)
    report_path = output.with_suffix(output.suffix + ".json")
    _no_symlinks(report_path, recursive=False)
    if output.exists() or report_path.exists():
        raise ValueError("refusing to overwrite an existing PDF or probe report")
    return output, report_path


def _validate_request(root, tool4d, output, component, confirm_print,
                      confirm_printer, *, profile=None, pdftotext=None):
    if not confirm_print:
        raise ValueError("real print submission requires --confirm-real-print")
    if not confirm_printer:
        raise ValueError("the installed queue must be acknowledged with --confirm-printer-installed")
    profile = _runtime_profile() if profile is None else profile
    if (profile.get("platform") != "win32"
            or profile.get("machine") not in {"amd64", "x86_64"}
            or profile.get("pointer_size") != 8
            or profile.get("native_arch") != PROCESSOR_ARCHITECTURE_AMD64):
        raise ValueError("the probe requires a native Windows x64 process and OS")
    if type(profile.get("build")) is not int or profile["build"] < MIN_WINDOWS_BUILD:
        raise ValueError("the probe requires Windows 11 24H2 (build 26100) or newer")
    output, report_path = _validate_output(output)

    root = Path(root).absolute()
    _no_symlinks(root, recursive=False)
    root = root.resolve()
    config = _read_json(root / "template.json")
    if config.get("initialized") is not True:
        raise ValueError("initialize the destination before testing")

    tool4d = _regular_file(tool4d, "tool4d")
    if _pe_machine(tool4d) != IMAGE_FILE_MACHINE_AMD64:
        raise ValueError("tool4d must be a native Windows x64 executable")
    pdftotext = shutil.which("pdftotext") if pdftotext is None else pdftotext
    if not pdftotext:
        raise ValueError("the PDF print probe requires pdftotext")
    pdftotext = _regular_file(pdftotext, "pdftotext")

    cli = root / "build" / "windows-x64" / (config["cli"] + ".exe")
    _regular_file(cli, "Windows x64 CLI")
    manifest = verify(root, "windows-x64", cli)
    if manifest.get("execution") != "passed":
        raise ValueError("Windows x64 CLI manifest must record native execution as passed")

    fixture = root / "tests" / "host"
    source = (Path(component).absolute() if component is not None
              else root / "component" / config["repository"])
    _no_symlinks(fixture)
    _no_symlinks(source)
    if not source.is_dir():
        raise ValueError("component must be an existing directory")
    bundled_cli = source / "Resources" / "bin" / "Windows" / (config["cli"] + ".exe")
    _regular_file(bundled_cli, "component Windows CLI")
    if _sha256(bundled_cli) != manifest["binary_sha256"]:
        raise ValueError("component Windows CLI does not match the current native build manifest")

    return {
        "root": root, "config": config, "tool4d": tool4d, "pdftotext": pdftotext,
        "fixture": fixture, "source": source, "output": output, "report_path": report_path,
        "manifest": manifest,
    }


class _SpoolerQueue:
    def __init__(self):
        if sys.platform != "win32":
            raise ValueError("Windows spooler observation is available only on Windows")
        self._winspool = ctypes.WinDLL("winspool.drv", use_last_error=True)
        self._winspool.OpenPrinterW.argtypes = [
            wintypes.LPWSTR, ctypes.POINTER(wintypes.HANDLE), wintypes.LPVOID]
        self._winspool.OpenPrinterW.restype = wintypes.BOOL
        self._winspool.ClosePrinter.argtypes = [wintypes.HANDLE]
        self._winspool.ClosePrinter.restype = wintypes.BOOL
        self._winspool.EnumJobsW.argtypes = [
            wintypes.HANDLE, wintypes.DWORD, wintypes.DWORD, wintypes.DWORD,
            ctypes.POINTER(ctypes.c_ubyte), wintypes.DWORD,
            ctypes.POINTER(wintypes.DWORD), ctypes.POINTER(wintypes.DWORD)]
        self._winspool.EnumJobsW.restype = wintypes.BOOL
        self._handle = wintypes.HANDLE()
        if not self._winspool.OpenPrinterW(PRINTER_NAME, ctypes.byref(self._handle), None):
            raise ctypes.WinError(ctypes.get_last_error())

    def jobs(self):
        needed = wintypes.DWORD()
        returned = wintypes.DWORD()
        ok = self._winspool.EnumJobsW(
            self._handle, 0, 0xFFFFFFFF, 1, None, 0,
            ctypes.byref(needed), ctypes.byref(returned))
        error = ctypes.get_last_error()
        if not ok and error not in (0, 122):
            raise ctypes.WinError(error)
        if needed.value == 0:
            return []
        buffer = ctypes.create_string_buffer(needed.value)
        if not self._winspool.EnumJobsW(
                self._handle, 0, 0xFFFFFFFF, 1,
                ctypes.cast(buffer, ctypes.POINTER(ctypes.c_ubyte)), needed.value,
                ctypes.byref(needed), ctypes.byref(returned)):
            raise ctypes.WinError(ctypes.get_last_error())
        entries = ctypes.cast(buffer, ctypes.POINTER(_JobInfo1))
        return [{"id": int(entries[index].JobId),
                 "document": entries[index].pDocument or ""}
                for index in range(returned.value)]

    def close(self):
        if self._handle and not self._winspool.ClosePrinter(self._handle):
            raise ctypes.WinError(ctypes.get_last_error())
        self._handle = wintypes.HANDLE()


def _observe(jobs, baseline, observed):
    for job in jobs:
        if job["id"] in baseline:
            continue
        document = job["document"]
        previous = observed.setdefault(job["id"], document)
        if previous != document:
            raise ValueError("spooler document name changed during observation")


def _validate_observation(selector, observed):
    if not isinstance(selector, str) or not re.fullmatch(r"4dpdf:[0-9a-f]{32}", selector):
        raise ValueError("4D did not report a valid registration selector")
    if len(observed) != 1 or next(iter(observed.values())) != selector:
        raise ValueError("observed spooler document name does not exactly match the 4D selector")


def _validate_host_report(report, compiled):
    if (not isinstance(report, dict) or report.get("success") is not True
            or report.get("finished") is not True or report.get("compiled") is not compiled
            or report.get("actionStarted") is not True
            or report.get("actionFinished") is not True):
        raise ValueError("4D print probe did not finish in the expected component mode")
    result = report.get("result")
    registration = report.get("registration")
    if (not isinstance(result, dict) or result.get("ok") is not True
            or not isinstance(result.get("value"), dict)
            or result["value"].get("outcome") != "succeeded"
            or report.get("fileExists") is not True
            or not isinstance(registration, dict)
            or not isinstance(registration.get("id"), str)
            or not re.fullmatch(r"[0-9a-f]{32}", registration["id"])
            or registration.get("selector") != "4dpdf:" + registration["id"]):
        raise ValueError("4D printer did not report a successful registered job")
    return registration["selector"]


def _copy_new_file(source, destination):
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL
    descriptor = os.open(destination, flags, 0o600)
    with Path(source).open("rb") as input_file, os.fdopen(descriptor, "wb") as output_file:
        shutil.copyfileobj(input_file, output_file)


def _write_new_text(destination, text):
    descriptor = os.open(destination, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(descriptor, "w", encoding="utf-8", newline="\n") as output_file:
        output_file.write(text)


def test_windows_print(root, tool4d, output, *, component=None, confirm_print=False,
                       confirm_printer=False):
    request = _validate_request(root, tool4d, output, component, confirm_print,
                                confirm_printer)
    queue = _SpoolerQueue()
    staging = None
    staging_created = False
    process = None
    try:
        baseline_jobs = queue.jobs()
        if baseline_jobs:
            raise ValueError("the target spooler queue must be idle before the probe")
        build = request["root"] / "build"
        _no_symlinks(build, recursive=False)
        build.mkdir(exist_ok=True)
        staging = build / ("pdf-print-probe-windows-" + uuid.uuid4().hex)
        staging.mkdir()
        staging_created = True
        host = staging / "Host"
        shutil.copytree(request["fixture"], host, ignore=shutil.ignore_patterns(
            "DerivedData", "userPreferences.*", "Data", "Logs"))
        (host / "environment4d.json").unlink(missing_ok=True)
        package = host / "Components" / (request["config"]["repository"] + ".4dbase")
        ignores = ["userPreferences.*", "Data", "Logs"]
        if component is None:
            ignores.append("DerivedData")
        shutil.copytree(request["source"], package, ignore=shutil.ignore_patterns(*ignores))
        pdf = host / "probe.pdf"
        report_path = host / "report.json"
        arguments = [
            str(request["tool4d"]), str(host / "Project" / "Host.4DProject"),
            "--skip-onstartup", "--startup-method=WindowsPrintProbe", "--dataless",
            "--user-param=" + str(pdf),
        ]
        process = subprocess.Popen(arguments, shell=False)
        observed = {}
        deadline = time.monotonic() + MAX_HOST_SECONDS
        try:
            while process.poll() is None:
                _observe(queue.jobs(), set(), observed)
                if time.monotonic() >= deadline:
                    raise TimeoutError("4D probe timed out; the submitted job may still produce output")
                time.sleep(POLL_SECONDS)
            _observe(queue.jobs(), set(), observed)
        finally:
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
        if process.returncode != 0:
            raise ValueError("tool4d exited unsuccessfully; inspect retained probe staging: " + str(staging))
        if not report_path.is_file() or report_path.is_symlink():
            raise ValueError("4D did not write its report; inspect retained probe staging: " + str(staging))
        host_report = _read_json(report_path)
        selector = _validate_host_report(host_report, component is not None)
        _validate_observation(selector, observed)
        if not pdf.is_file() or pdf.is_symlink() or pdf.stat().st_size == 0:
            raise ValueError("the successful spooler job did not produce a nonempty PDF")
        text = subprocess.run(
            [str(request["pdftotext"]), str(pdf), "-"], check=True,
            capture_output=True, text=True, timeout=30, shell=False).stdout
        if text.strip() != "PDF print probe":
            raise ValueError("printed PDF does not contain the expected text")
        evidence = {
            "schema": 1,
            "result": "passed",
            "commit": request["manifest"]["commit"],
            "target": "windows-x64",
            "component_mode": "compiled" if component is not None else "source",
            "native_cli_sha256": request["manifest"]["binary_sha256"],
            "tool4d_sha256": _sha256(request["tool4d"]),
            "pdf_sha256": _sha256(pdf),
            "spooler_queue": PRINTER_NAME,
            "spooler_job_id": next(iter(observed)),
            "spooler_document_name": selector,
            "host_report": host_report,
        }
        _copy_new_file(pdf, request["output"])
        _write_new_text(request["report_path"], json.dumps(evidence, indent=2) + "\n")
        shutil.rmtree(staging)
        staging_created = False
        return evidence
    finally:
        try:
            queue.close()
        finally:
            if process is not None and process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
            elif process is None and staging_created:
                shutil.rmtree(staging)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--tool4d", type=Path, required=True)
    parser.add_argument("--component", type=Path, help="unpacked compiled .4dbase")
    parser.add_argument("--output", type=Path, required=True, help="new absolute PDF destination")
    parser.add_argument("--confirm-real-print", action="store_true",
                        help="explicitly authorize this one real virtual-printer job")
    parser.add_argument("--confirm-printer-installed", action="store_true",
                        help="confirm Generic Print to PDF (Silent) is installed and approved")
    args = parser.parse_args(argv)
    try:
        test_windows_print(
            args.root, args.tool4d, args.output, component=args.component,
            confirm_print=args.confirm_real_print,
            confirm_printer=args.confirm_printer_installed)
    except (ValueError, OSError, subprocess.SubprocessError, TimeoutError,
            KeyError, TypeError) as error:
        print("Windows PDF print probe failed: " + str(error), file=sys.stderr)
        return 1
    print("Native Windows x64 4D PDF print probe passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
