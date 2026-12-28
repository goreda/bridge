#!/usr/bin/env python3
"""The shape gate goes red on a row that carries a delimiter inside a cell, and green on a clean row.

The failure this guards against is silent: a verdict cell that quotes a pipe-bearing line does not look wrong, it looks
like a wider row. So the test writes the bad row on purpose and requires the gate to refuse it.
"""
import pathlib
import subprocess
import sys
import tempfile

GATE = pathlib.Path(__file__).resolve().parent / "check-returns-row-shape.py"
HEADER = "| card | lab | date | verdict | lab pin | card commit today | push | reply | state |"


def run(body, all_mode):
    d = pathlib.Path(tempfile.mkdtemp())
    (d / "RETURNS-X.md").write_text(body, encoding="utf-8")
    args = [sys.executable, str(GATE)] + (["--all"] if all_mode else []) + ["RETURNS-X.md"]
    r = subprocess.run(args, capture_output=True, text=True, cwd=str(d),
                       env={"CUT_ROOT": str(d), "PATH": "/usr/bin:/bin"})
    return r.returncode, r.stdout


def main():
    # The last cell is a state, not the column name: the first version of this fixture wrote "state" there, and the
    # gate refused it correctly (ROW_STATE_UNRECOGNISED). The clean row has to be a row the gate should accept.
    clean = HEADER + "\n| `a` | 1ns | d | fine | `p` | `c` | push | reply | returned-unlanded |\n"
    bad = HEADER + "\n| `a` | 1ns | d | quoted `x | y` | `p` | `c` | push | reply | returned-unlanded |\n"
    ok = 0
    rc, out = run(clean, True)
    if rc != 0:
        print("FAIL clean row refused: " + out.strip()); ok = 1
    rc, out = run(bad, True)
    if rc == 0 or "ROW_SHAPE_FAIL" not in out:
        print("FAIL quoted pipe accepted: " + out.strip()); ok = 1
    print("RETURNS_ROW_SHAPE_TEST_RED" if ok else "RETURNS_ROW_SHAPE_TEST_OK")
    return ok


if __name__ == "__main__":
    sys.exit(main())
