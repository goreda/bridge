#!/usr/bin/env python3
"""Rule 190's negative test: a packet carrying product source is red, a harness-only packet is green."""
import os
import pathlib
import subprocess
import sys
import tempfile


def case(files):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        pkt = root / "packets" / "dia-20261223-0320" / "a-card"
        for rel in files:
            f = pkt / rel
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text("x\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-no-product-source.py"), "packets/dia-20261223-0320"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def main():
    red = case(["SPEC.md", "files/Sources/GorAVMetalPresenter/core/FrameCadence.swift"])
    green = case(["SPEC.md", "files/check.py", "files/mutate.py", "files/witness-main.swift"])
    ok = red.returncode == 1 and "PRODUCT_SOURCE" in red.stdout and green.returncode == 0 and "NO_PRODUCT_SOURCE_OK" in green.stdout
    print(("PASS" if ok else "FAIL") + f" with-source={red.returncode} ({red.stdout.strip().splitlines()[0] if red.stdout.strip() else ''}) harness-only={green.returncode}")
    print("TEST_NO_PRODUCT_SOURCE_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
