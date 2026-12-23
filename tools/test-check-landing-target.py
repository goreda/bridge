#!/usr/bin/env python3
"""The intake gate's own negative test: without the frozen list, the same tree is red."""
import subprocess
import sys

CHECK = "tools/check-landing-target.py"


def run(args):
    return subprocess.run([sys.executable, CHECK, *args], capture_output=True, text=True)


def main():
    red = run(["--baseline", "/dev/null"])
    green = run([])
    ok = red.returncode == 1 and "LANDING_TARGET_RED" in red.stdout and green.returncode == 0 and "LANDING_TARGET_OK" in green.stdout
    print(("PASS" if ok else "FAIL") + f" no-baseline={red.returncode} ({red.stdout.strip().splitlines()[-2] if len(red.stdout.strip().splitlines()) > 1 else ''}) with-baseline={green.returncode}")
    print("TEST_CHECK_LANDING_TARGET_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
