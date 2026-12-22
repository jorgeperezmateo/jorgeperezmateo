"""Read-only, deliberately limited Linux configuration audit for owned lab systems."""
import argparse
import json
import stat
from pathlib import Path


def audit(root: Path):
    root = root.resolve(strict=True)
    findings = []

    def result(check, state, detail):
        findings.append(dict(check=check, state=state, detail=detail))

    # File mode only; do not read credentials.
    for rel, forbidden in (("etc/passwd", 0o022), ("etc/shadow", 0o007)):
        entry = root / rel
        try:
            if any(parent.is_symlink() for parent in (entry, entry.parent)):
                result(rel, "UNKNOWN", "symbolic link; not inspected")
                continue
            mode = entry.lstat().st_mode
            if not stat.S_ISREG(mode):
                result(rel, "UNKNOWN", "not a regular file")
                continue
            result(rel, "WARN" if mode & forbidden else "PASS",
                   "disallowed permission bits present" if mode & forbidden else "selected mode bits acceptable")
        except OSError:
            result(rel, "UNKNOWN", "file metadata could not be read")

    ssh = root / "etc/ssh/sshd_config"
    try:
        if any(p.is_symlink() for p in (ssh, ssh.parent, ssh.parent.parent)):
            raise ValueError("symbolic link")
        if not stat.S_ISREG(ssh.lstat().st_mode) or ssh.stat().st_size > 256_000:
            raise ValueError("not a small regular config")
        lines = [line.split("#", 1)[0].split() for line in ssh.read_text(encoding="utf-8").splitlines()]
        directives = [line for line in lines if line]
        if any(line[0].lower() in {"include", "match"} for line in directives):
            result("ssh-global", "UNKNOWN", "Include or Match present; evaluate effective configuration separately")
        else:
            for name in ("permitrootlogin", "passwordauthentication"):
                values = [line[1:] for line in directives if line[0].lower() == name]
                state = "PASS" if values == [["no"]] else "WARN" if len(values) == 1 and len(values[0]) == 1 else "UNKNOWN"
                result("ssh-" + name, state,
                       "explicit no" if state == "PASS" else "not explicitly disabled or ambiguous")
    except (OSError, UnicodeError, ValueError):
        result("ssh-global", "UNKNOWN", "configuration unavailable or unsupported")
    return findings


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, required=True, help="explicit authorized lab root; / for owned VM")
    args = parser.parse_args()
    print(json.dumps(audit(args.root), indent=2))
