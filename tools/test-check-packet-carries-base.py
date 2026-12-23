#!/usr/bin/env python3
"""Rule 193's negative test: base bytes green, the same file with a change applied red."""
import hashlib
import os
import pathlib
import subprocess
import sys
import tempfile

BASE = b"let a = 1\n"
CHANGED = b"let a = 1\nlet b = 2\n"


def case(payload, declare):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        pkt = root / "packets" / "dia-20261223-0345" / "a-card"
        (pkt / "files").mkdir(parents=True)
        (pkt / "files" / "app.js").write_bytes(payload)
        sha = hashlib.sha256(BASE).hexdigest()
        (pkt / "SPEC.md").write_text(("Base: middots 9148d1f8\nbase blob sha256 `%s`\n" % sha) if declare else "Base: middots 9148d1f8\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-packet-carries-base.py"), "packets/dia-20261223-0345"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def main():
    good = case(BASE, True)
    changed = case(CHANGED, True)
    unnamed = case(BASE, False)
    ok = good.returncode == 0 and changed.returncode == 1 and "PACKET_CARRIES_CHANGE" in changed.stdout and unnamed.returncode == 1
    print(("PASS" if ok else "FAIL") + f" base-bytes={good.returncode} change-applied={changed.returncode} base-unnamed={unnamed.returncode}")
    print("TEST_PACKET_CARRIES_BASE_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
