"""Small offline backup lab: copy, manifest SHA-256, verify, restore to a new directory."""
import argparse
import hashlib
import json
import re
import shutil
import stat
from pathlib import Path, PurePosixPath

LIMIT = 100 * 1024 * 1024


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def safe_name(name):
    p = PurePosixPath(name)
    if not name or p.is_absolute() or p.as_posix() != name or any(
        not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", part) or part.endswith(".")
        or part.split(".")[0].upper() in {"CON","PRN","AUX","NUL",*(f"COM{i}" for i in range(1,10)),*(f"LPT{i}" for i in range(1,10))}
        for part in p.parts
    ) or not p.parts:
        raise ValueError("unsafe or unsupported relative name")
    return p


def files_in(root):
    if root.is_symlink() or not root.is_dir():
        raise ValueError("expected real directory")
    total = 0
    results = {}
    seen = set()
    for entry in sorted(root.rglob("*")):
        name = entry.relative_to(root).as_posix()
        safe_name(name)
        if name.casefold() in seen:
            raise ValueError("case-insensitive name collision")
        seen.add(name.casefold())
        mode = entry.lstat().st_mode
        if stat.S_ISDIR(mode):
            continue
        if not stat.S_ISREG(mode) or entry.is_symlink():
            raise ValueError("links and special files are not supported")
        total += entry.stat().st_size
        if total > LIMIT:
            raise ValueError("lab data exceeds 100 MiB")
        results[name] = digest(entry)
    return results


def separate(source, destination):
    if destination.exists() or destination.is_symlink():
        raise FileExistsError("destination already exists")
    a, b = source.resolve(strict=True), destination.resolve()
    if a == b or a in b.parents or b in a.parents:
        raise ValueError("source and destination overlap")


def copy_files(source, destination, manifest):
    for name in manifest:
        relative = safe_name(name)
        target = destination / relative
        target.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        with (source / relative).open("rb") as src, target.open("xb") as dst:
            shutil.copyfileobj(src, dst)
        target.chmod(0o600)


def backup(source, destination):
    separate(source, destination)
    expected = files_in(source)
    destination.mkdir(mode=0o700)
    data = destination / "data"
    data.mkdir(mode=0o700)
    copy_files(source, data, expected)
    if files_in(data) != expected:
        raise ValueError("source changed or copy failed; incomplete destination")
    manifest = destination / "manifest.json"
    with manifest.open("x", encoding="utf-8") as file:
        json.dump({"version": 1, "files": expected}, file, indent=2, sort_keys=True)
    manifest.chmod(0o600)
    return verify(destination)


def verify(bundle):
    manifest = bundle / "manifest.json"
    if bundle.is_symlink() or manifest.is_symlink() or not manifest.is_file():
        raise ValueError("missing or unsafe manifest")
    if manifest.stat().st_size > 2_000_000:
        raise ValueError("manifest too large")
    def unique(pairs):
        obj = {}
        for key, value in pairs:
            if key in obj:
                raise ValueError("duplicate key")
            obj[key] = value
        return obj
    record = json.loads(manifest.read_text(encoding="utf-8"), object_pairs_hook=unique)
    if not isinstance(record, dict) or set(record) != {"version", "files"} or record["version"] != 1 or not isinstance(record["files"], dict):
        raise ValueError("invalid manifest")
    expected = record["files"]
    for name, value in expected.items():
        safe_name(name)
        if not isinstance(value, str) or not re.fullmatch(r"[a-f0-9]{64}", value):
            raise ValueError("invalid digest")
    if files_in(bundle / "data") != expected:
        raise ValueError("backup verification failed")
    return expected


def restore(bundle, destination):
    separate(bundle, destination)
    expected = verify(bundle)
    destination.mkdir(mode=0o700)
    copy_files(bundle / "data", destination, expected)
    if files_in(destination) != expected:
        raise ValueError("restore verification failed")
    return expected


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("backup", "verify", "restore"))
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path, nargs="?")
    args = parser.parse_args()
    if (args.operation != "verify") != (args.destination is not None):
        parser.error("backup/restore require destination; verify does not")
    result = verify(args.source) if args.operation == "verify" else (
        backup(args.source, args.destination) if args.operation == "backup" else restore(args.source, args.destination))
    print(f"PASS: {args.operation}: {len(result)} files verified")
