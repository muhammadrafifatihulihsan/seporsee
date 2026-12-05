"""Verify pinned seporsee skills, and optionally provision workspace-only skills."""

import argparse
import hashlib
import io
import json
import re
import sys
import urllib.request
import zipfile
from pathlib import Path, PurePosixPath


ROOT = Path(__file__).resolve().parent.parent
LOCK = ROOT / ".agents/skill-inventory.lock.json"


def folder_digest(files):
    digest = hashlib.sha256()
    for name, payload in sorted(files.items()):
        if b"\x00" not in payload:
            try:
                payload.decode("utf-8")
            except UnicodeDecodeError:
                pass
            else:
                payload = payload.replace(b"\r\n", b"\n")
        digest.update(name.encode("utf-8") + b"\x00" + hashlib.sha256(payload).digest())
    return digest.hexdigest()


def checked_path(relative_path, parent):
    path = PurePosixPath(relative_path)
    if path.is_absolute() or ".." in path.parts or "\\" in relative_path or ":" in relative_path:
        raise ValueError(f"Invalid path: {relative_path}")
    destination = parent.joinpath(*path.parts)
    if not destination.resolve().is_relative_to(parent.resolve()):
        raise ValueError(f"Path leaves its parent: {relative_path}")
    return destination


def source_archive(source):
    repository, revision = source["repository"], source["revision"]
    if not re.fullmatch(r"[\w.-]+/[\w.-]+", repository) or not re.fullmatch(r"[0-9a-f]{40}", revision):
        raise ValueError(f"Unpinned GitHub source: {repository}")
    url = f"https://codeload.github.com/{repository}/zip/{revision}"
    with urllib.request.urlopen(url, timeout=30) as response:
        payload = response.read(20_000_001)
    if len(payload) > 20_000_000:
        raise ValueError(f"Source archive exceeds the download limit: {repository}")
    return zipfile.ZipFile(io.BytesIO(payload))


def archive_files(archive, source_path):
    prefix = f"{source_path}/"
    files = {}
    for entry in archive.infolist():
        unrooted = entry.filename.partition("/")[2]
        if not entry.is_dir() and unrooted.startswith(prefix):
            relative = unrooted[len(prefix):]
            if relative in files or (entry.external_attr >> 16) & 0o170000 == 0o120000:
                raise ValueError(f"Duplicate or linked archive entry: {relative}")
            files[relative] = archive.read(entry)
    return files


def matches(skill, files):
    return (
        "SKILL.md" in files
        and len(files) == skill["fileCount"]
        and folder_digest(files) == skill["sha256"]
    )


def verify_installed(skill, destination):
    files = {}
    for path in destination.rglob("*"):
        if path.is_symlink():
            raise ValueError(f"Linked file inside skill: {path}")
        if path.is_file():
            files[path.relative_to(destination).as_posix()] = path.read_bytes()
    if not matches(skill, files):
        raise ValueError(f"Missing or changed skill: {skill['destination']}")


def provision_local(source, skill, destination, archives):
    repository = source["repository"]
    if repository not in archives:
        archives[repository] = source_archive(source)
    files = archive_files(archives[repository], skill["sourcePath"])
    if not matches(skill, files):
        raise ValueError(f"Pinned download failed integrity verification: {skill['name']}")
    entries = [(checked_path(name, destination), payload) for name, payload in files.items()]
    destination.mkdir(parents=True, exist_ok=False)
    for target, payload in entries:
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open("xb") as output:
            output.write(payload)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--install-local", action="store_true", help="Install missing workspace-only skills")
    options = parser.parse_args()
    manifest = json.loads(LOCK.read_text(encoding="utf-8"))
    archives = {}
    count = 0
    try:
        for source in manifest["sources"]:
            for skill in source["skills"]:
                dest = checked_path(skill["destination"], ROOT)
                if skill["mode"] == "local":
                    if not dest.resolve().is_relative_to(ROOT / ".agents/plugins/local"):
                        raise ValueError(f"Local install would touch a shared directory: {dest}")
                    if options.install_local and not dest.exists():
                        provision_local(source, skill, dest, archives)
                verify_installed(skill, dest)
                count += 1
    except (OSError, ValueError, zipfile.BadZipFile) as failure:
        print(f"Skill verification failed: {failure}", file=sys.stderr)
        return 1
    finally:
        for archive in archives.values():
            archive.close()
    print(f"Verified {count} pinned skill bundles, including supporting files.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
