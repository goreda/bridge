#!/usr/bin/env python3
"""Rule 196's negative test: a packet carrying the base file is red, a text-only packet is green."""
import os
import pathlib
import subprocess
import sys
import tempfile


def case(files):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        pkt = root / "packets" / "dia-20261223-0345" / "a-card"
        for rel in files:
            f = pkt / rel
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text("x\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-packet-no-base-bytes.py"), "packets/dia-20261223-0345"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def main():
    red = case(["SPEC.md", "files/app.js"])
    green = case(["SPEC.md", "files/check.py", "files/witness-main.swift"])
    ok = red.returncode == 1 and "PACKET_BASE_BYTES" in red.stdout and green.returncode == 0 and "PACKET_NO_BASE_BYTES_OK" in green.stdout
    print(("PASS" if ok else "FAIL") + f" with-base-file={red.returncode} text-only={green.returncode}")
    print("TEST_PACKET_NO_BASE_BYTES_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
