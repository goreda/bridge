#!/usr/bin/env python3
"""Rule 195's negative test: a target added to the list but silent in the output is red, not pass."""
import pathlib
import subprocess
import sys
import tempfile


def case(targets, output, verdict):
    with tempfile.TemporaryDirectory() as d:
        p = pathlib.Path(d)
        (p / "t").write_text(targets, encoding="utf-8")
        (p / "o").write_text(output, encoding="utf-8")
        (p / "v").write_text(verdict, encoding="utf-8")
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-verdict-targets.py"),
                               "--verdict", str(p / "v"), "--targets", str(p / "t"), "--output", str(p / "o")],
                              capture_output=True, text=True)


def main():
    green = case("a\nb\n", "TARGET a\nTARGET b\n", "target=a result=PASS\ntarget=b result=PASS\n")
    silent = case("a\nb\n", "TARGET a\n", "target=a result=PASS\ntarget=b result=PASS\n")
    absent = case("a\n", "TARGET a\n", "target=a result=PASS\ntarget=c result=PASS\n")
    ok = green.returncode == 0 and silent.returncode == 1 and "VERDICT_TARGET_NO_OUTPUT b" in silent.stdout and absent.returncode == 1 and "VERDICT_TARGET_NOT_IN_WORKFLOW c" in absent.stdout
    print(("PASS" if ok else "FAIL") + f" green={green.returncode} listed-but-silent={silent.returncode} not-in-list={absent.returncode}")
    print("TEST_VERDICT_TARGETS_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
