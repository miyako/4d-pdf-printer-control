#!/usr/bin/env python3
"""Opt-in real macOS 4D PDF print test; requires tool4d and pdftotext."""
import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from test_4d import _no_symlinks, _read_json


def test_print(root, tool4d, component=None):
    root = Path(root).resolve()
    if sys.platform != "darwin":
        raise ValueError("the PDF print probe requires macOS")
    if not shutil.which("pdftotext"):
        raise ValueError("the PDF print probe requires pdftotext")
    config = _read_json(root / "template.json")
    if not config["initialized"]:
        raise ValueError("initialize the destination before testing")
    fixture = root / "tests/host"
    source = Path(component).absolute() if component else root / "component" / config["repository"]
    _no_symlinks(fixture)
    _no_symlinks(source)
    build = root / "build"
    _no_symlinks(build, recursive=False)
    build.mkdir(exist_ok=True)
    for output in (build / "pdf-print-probe.pdf", build / "pdf-print-probe.json"):
        _no_symlinks(output, recursive=False)
        output.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory(prefix="PDF print 日本語 ' \" ", dir=build) as temp:
        host = Path(temp) / "Host"
        shutil.copytree(fixture, host, ignore=shutil.ignore_patterns(
            "DerivedData", "userPreferences.*", "Data", "Logs"))
        (host / "environment4d.json").unlink()
        package = host / "Components" / (config["repository"] + ".4dbase")
        ignored = ["userPreferences.*", "Data", "Logs"]
        if component is None:
            ignored.append("DerivedData")
        shutil.copytree(source, package, ignore=shutil.ignore_patterns(*ignored))
        pdf = host / "probe.pdf"
        subprocess.run([str(Path(tool4d).resolve()), str(host / "Project/Host.4DProject"),
                        "--skip-onstartup", "--startup-method=PrintProbe", "--dataless",
                        "--user-param=" + str(pdf)], check=True, timeout=120)
        report = _read_json(host / "report.json")
        if (report.get("compiled") is not (component is not None)
                or report.get("actionStarted") is not True
                or report.get("fileExists") is not True
                or report.get("result", {}).get("ok") is not False
                or report["result"].get("error", {}).get("code") != "indeterminate"):
            raise ValueError("unexpected 4D PDF print report: " + json.dumps(report))
        text = subprocess.run(["pdftotext", str(pdf), "-"], check=True, capture_output=True,
                              text=True, timeout=30).stdout
        if text.strip() != "PDF print probe":
            raise ValueError("printed PDF does not contain the expected text")
        shutil.copyfile(pdf, build / "pdf-print-probe.pdf")
        (build / "pdf-print-probe.json").write_text(json.dumps(report, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--tool4d", type=Path, required=True)
    parser.add_argument("--component", type=Path, help="unpacked compiled .4dbase")
    args = parser.parse_args()
    try:
        test_print(args.root, args.tool4d, args.component)
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        print("PDF print probe failed: " + str(error), file=sys.stderr)
        return 1
    print("4D PDF print probe passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
