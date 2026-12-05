"""Regression checks for the pinned skill verifier."""

import io
import runpy
import subprocess
import unittest
import zipfile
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
            "name": "sample",
            "sourcePath": "skills/sample",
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

    def test_provision_repairs_missing_files_and_preserves_local_edits(self):
        with TemporaryDirectory() as directory, zipfile.ZipFile(io.BytesIO(), "w") as archive:
            root = Path(directory)
            for name, content in self.files.items():
                archive.writestr(f"snapshot/skills/sample/{name}", content)

            source = {"repository": "test/skills"}
            archives = {"test/skills": archive}
            reference = root / "references/example.md"
            reference.parent.mkdir()
            reference.write_bytes(b"Local edits\n")
            with self.assertRaisesRegex(ValueError, "local changes"):
                verifier["provision_local"](source, self.pin, root, archives)
            self.assertEqual(reference.read_bytes(), b"Local edits\n")
            self.assertFalse((root / "SKILL.md").exists())

            reference.write_bytes(self.files["references/example.md"].replace(b"\n", b"\r\n"))
            verifier["provision_local"](source, self.pin, root, archives)
            verifier["verify_installed"](self.pin, root)
            self.assertTrue(reference.read_bytes().endswith(b"\r\n"))

    def test_bootstrap_materializes_sparse_tools_only(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            subprocess.run(["git", "init", "-q"], cwd=root, check=True)
            skill = root / ".agents/skills/sample/SKILL.md"
            plugin = root / ".agents/plugins/packages/sample/plugin.json"
            for file in (skill, plugin):
                file.parent.mkdir(parents=True)
                file.write_bytes(b"Initial content\n")
            subprocess.run(["git", "add", "--", ".agents"], cwd=root, check=True)

            skill.unlink()
            plugin.write_bytes(b"User changes\n")
            with self.assertRaisesRegex(ValueError, "Missing or invalid tracked tooling file"):
                verifier["verify_shared_tools"](root)
            self.assertFalse(skill.exists())

            subprocess.run(
                ["git", "update-index", "--skip-worktree", "--", skill.relative_to(root).as_posix()],
                cwd=root, check=True,
            )
            self.assertEqual(verifier["verify_shared_tools"](root), 2)
            self.assertEqual(skill.read_text(encoding="utf-8"), "Initial content\n")
            self.assertEqual(plugin.read_bytes(), b"User changes\n")


if __name__ == "__main__":
    unittest.main()
