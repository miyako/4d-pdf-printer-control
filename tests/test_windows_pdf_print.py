import importlib.util
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "scripts"
sys.path.insert(0, str(SCRIPTS))
spec = importlib.util.spec_from_file_location("windows_pdf_print_probe", SCRIPTS / "test_windows_pdf_print.py")
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)


class WindowsProbeGuardTests(unittest.TestCase):
    def _minimal_request(self, root):
        config = {"initialized": True, "repository": "component", "cli": "cli"}
        (root / "template.json").write_text(json.dumps(config), encoding="utf-8")
        (root / "tests" / "host").mkdir(parents=True)
        cli = root / "build" / "windows-x64" / "cli.exe"
        cli.parent.mkdir(parents=True)
        cli.write_bytes(b"native cli")
        bundled = root / "component" / "component" / "Resources" / "bin" / "Windows" / "cli.exe"
        bundled.parent.mkdir(parents=True)
        bundled.write_bytes(b"native cli")
        tool4d = root / "tool4d.exe"
        header = bytearray(0x40)
        header[:2] = b"MZ"
        header[0x3C:0x40] = (0x40).to_bytes(4, "little")
        tool4d.write_bytes(header + b"PE\0\0" + probe.IMAGE_FILE_MACHINE_AMD64.to_bytes(2, "little"))
        pdftotext = root / "pdftotext.exe"
        pdftotext.write_bytes(b"test executable")
        return cli, tool4d, pdftotext

    def test_probe_requires_both_explicit_acknowledgements_before_platform_or_io(self):
        with patch.object(probe, "_runtime_profile") as profile, \
                patch.object(probe.subprocess, "Popen") as launch:
            with self.assertRaisesRegex(ValueError, "--confirm-real-print"):
                probe._validate_request(".", "tool4d.exe", "result.pdf", None, False, False)
            profile.assert_not_called()
            launch.assert_not_called()
            with self.assertRaisesRegex(ValueError, "--confirm-printer-installed"):
                probe._validate_request(".", "tool4d.exe", "result.pdf", None, True, False)
            profile.assert_not_called()

    def test_command_without_acknowledgements_never_reaches_host_preflight(self):
        with patch.object(probe, "_runtime_profile") as profile, \
                patch.object(probe, "_SpoolerQueue") as queue:
            self.assertEqual(probe.main(["--tool4d", "tool4d.exe", "--output", "new.pdf"]), 1)
            profile.assert_not_called()
            queue.assert_not_called()

    def test_probe_rejects_non_native_and_old_windows_before_inspecting_files(self):
        profiles = (
            {"platform": "darwin", "machine": "amd64", "pointer_size": 8,
             "native_arch": 9, "build": 26100},
            {"platform": "win32", "machine": "amd64", "pointer_size": 8,
             "native_arch": 12, "build": 26100},
            {"platform": "win32", "machine": "amd64", "pointer_size": 8,
             "native_arch": 9, "build": 26099},
        )
        for profile in profiles:
            with self.subTest(profile=profile), self.assertRaises(ValueError):
                probe._validate_request(
                    "missing", "missing", "result.pdf", None, True, True, profile=profile)

    def test_pdf_output_must_be_new_and_existing_directory(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "existing.pdf"
            output.write_bytes(b"keep")
            with self.assertRaisesRegex(ValueError, "overwrite"):
                probe._validate_request(
                    "missing", "missing", output, None, True, True,
                    profile={"platform": "win32", "machine": "amd64", "pointer_size": 8,
                             "native_arch": 9, "build": 26100}, pdftotext="missing")
            self.assertEqual(output.read_bytes(), b"keep")
            with self.assertRaisesRegex(ValueError, "absolute"):
                probe._validate_output("relative.pdf")
            output.unlink()
            output.with_suffix(".pdf.json").write_text("keep", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "overwrite"):
                probe._validate_output(output)

    def test_spooler_observation_must_be_unique_and_match_registration(self):
        selector = "4dpdf:0123456789abcdef0123456789abcdef"
        probe._validate_observation(selector, {17: selector})
        for observed in ({}, {17: "wrong"}, {17: selector, 18: selector}):
            with self.subTest(observed=observed), self.assertRaises(ValueError):
                probe._validate_observation(selector, observed)
        with self.assertRaises(ValueError):
            probe._validate_observation("4dpdf:invalid", {17: "4dpdf:invalid"})

    def test_report_requires_completed_action_and_successful_print_result(self):
        report = {
            "success": True, "finished": True, "compiled": False,
            "actionStarted": True, "actionFinished": True,
            "result": {"ok": True, "value": {"outcome": "succeeded"}},
            "registration": {
                "id": "0123456789abcdef0123456789abcdef",
                "selector": "4dpdf:0123456789abcdef0123456789abcdef",
            },
            "fileExists": True,
        }
        self.assertEqual(probe._validate_host_report(report, False),
                         report["registration"]["selector"])
        report["actionFinished"] = False
        with self.assertRaises(ValueError):
            probe._validate_host_report(report, False)

    def test_tool4d_must_be_a_valid_amd64_pe(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "tool4d.exe"
            header = bytearray(0x40)
            header[:2] = b"MZ"
            header[0x3C:0x40] = (0x40).to_bytes(4, "little")
            path.write_bytes(header + b"PE\0\0" + probe.IMAGE_FILE_MACHINE_AMD64.to_bytes(2, "little"))
            self.assertEqual(probe._pe_machine(path), probe.IMAGE_FILE_MACHINE_AMD64)
            path.write_bytes(b"not-pe")
            with self.assertRaises(ValueError):
                probe._pe_machine(path)

    def test_exact_native_cli_manifest_is_required_before_probe_can_start(self):
        profile = {"platform": "win32", "machine": "amd64", "pointer_size": 8,
                   "native_arch": 9, "build": 26100}
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            cli, tool4d, pdftotext = self._minimal_request(root)
            args = (root, tool4d, root / "new.pdf", None, True, True)
            with patch.object(probe, "verify", side_effect=ValueError("missing manifest")) as verify:
                with self.assertRaisesRegex(ValueError, "missing manifest"):
                    probe._validate_request(*args, profile=profile, pdftotext=pdftotext)
                verify.assert_called_once_with(root.resolve(), "windows-x64", cli)
            digest = hashlib.sha256(cli.read_bytes()).hexdigest()
            with patch.object(probe, "verify", return_value={
                    "binary_sha256": digest, "execution": "not_run"}):
                with self.assertRaisesRegex(ValueError, "execution as passed"):
                    probe._validate_request(*args, profile=profile, pdftotext=pdftotext)
            with patch.object(probe, "verify", return_value={
                    "binary_sha256": digest, "execution": "passed"}) as verify:
                request = probe._validate_request(*args, profile=profile, pdftotext=pdftotext)
                self.assertEqual(request["manifest"]["execution"], "passed")
                verify.assert_called_once()


if __name__ == "__main__":
    unittest.main()
