"""Regression checks for the pinned skill verifier."""

import runpy
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

verifier = runpy.run_path(str(Path(__file__).with_name("verify-skills.py")))


class SkillVerificationTests(unittest.TestCase):
    def setUp(self):
        self.files = {
            "SKILL.md": b"# Sample skill\n",
            "references/example.md": b"Example reference\n",
        }
        self.pin = {
            "destination": "sample",
            "fileCount": len(self.files),
            "sha256": verifier["folder_digest"](self.files),
        }

    def test_checkout_line_endings_preserve_integrity(self):
        files = {name: content.replace(b"\n", b"\r\n") for name, content in self.files.items()}
        self.assertTrue(verifier["matches"](self.pin, files))

    def test_missing_or_changed_reference_fails_verification(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for name, content in self.files.items():
                target = root / name
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(content)
            verifier["verify_installed"](self.pin, root)

            reference = root / "references/example.md"
            reference.write_bytes(b"Changed content\n")
            with self.assertRaisesRegex(ValueError, "Missing or changed"):
                verifier["verify_installed"](self.pin, root)
            reference.unlink()
            with self.assertRaisesRegex(ValueError, "Missing or changed"):
                verifier["verify_installed"](self.pin, root)

    def test_unsafe_paths_are_rejected(self):
        with TemporaryDirectory() as directory:
            for name in ("../outside", "/absolute", "C:/absolute", "dir\\outside"):
                with self.subTest(name=name), self.assertRaises(ValueError):
                    verifier["checked_path"](name, Path(directory))


if __name__ == "__main__":
    unittest.main()
