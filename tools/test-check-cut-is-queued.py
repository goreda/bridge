#!/usr/bin/env python3
"""Rule 189's own negative test: the same cut is red with an empty queue and green with the row."""
import os
import pathlib
import subprocess
import sys
import tempfile

HEAD = "card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\treturn_kind\tintegrator\ttarget_tree\tlanding_commit\tverified_at\tarms_present\tpin_update\n"


def case(with_row):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-23\tx\t\tdispatched\t\t\t\t\t\t\t\t\n", encoding="utf-8")
        (root / "packets" / "dia-20261223-0320" / "a-card").mkdir(parents=True)
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n" + ("| `a-card` | `packets/dia-20261223-0320/a-card` | `private` | ready |\n" if with_row else ""), encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "packets/dia-20261223-0320"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def main():
    red, green = case(False), case(True)
    ok = red.returncode == 1 and "CUT_QUEUED_MISSING" in red.stdout and green.returncode == 0 and "CUT_QUEUED_OK" in green.stdout
    print(("PASS" if ok else "FAIL") + f" empty-queue={red.returncode} ({red.stdout.strip().splitlines()[0] if red.stdout.strip() else ''}) with-row={green.returncode}")
    print("TEST_CUT_QUEUED_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
