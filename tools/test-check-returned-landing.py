#!/usr/bin/env python3
"""The checker's own negative test: a returned row with a hole must go red."""
import pathlib
import subprocess
import sys
import tempfile

CHECK = pathlib.Path(__file__).with_name("check-returned-landing.py")
HEAD = "card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\treturn_kind\tintegrator\ttarget_tree\tlanding_commit\tverified_at\tarms_present\tpin_update\n"


def row(card, status, integrator="", tree="", commit=""):
    return f"{card}\tin2\t2026-12-23\tabc\t\t{status}\t\timplement\t{integrator}\t{tree}\t{commit}\t\t\t\n"


def run(text, expect):
    with tempfile.TemporaryDirectory() as d:
        p = pathlib.Path(d, "DISPATCH.tsv")
        p.write_text(HEAD + text, encoding="utf-8")
        r = subprocess.run([sys.executable, str(CHECK), "--dispatch", str(p), "--baseline", str(pathlib.Path(d, "none"))],
                           capture_output=True, text=True)
        out = r.stdout + r.stderr
        ok = r.returncode == expect
        print(("PASS" if ok else "FAIL") + f" expect={expect} got={r.returncode} :: " + " / ".join(out.strip().split("\n")[-2:]))
        return ok


def main():
    good = True
    good &= run(row("a-card", "landed", "in2", "gorav", "3788b9d7"), 0)
    good &= run(row("b-card", "returned-unlanded awaiting-tree"), 0)
    good &= run(row("b-card", "returned-unlanded awaiting-us"), 0)
    good &= run(row("b-card", "returned-unlanded in-repair"), 0)
    good &= run(row("c-card", "returned", "in2", "gorav", ""), 1)          # returned, no commit
    good &= run(row("d-card", "returned"), 1)                              # returned, nothing filled
    good &= run(row("e-card", "returned-unlanded", "in2", "gorav", ""), 1)  # unlanded, no reason
    good &= run(row("f-card", "returned-unlanded x", "in2", "gorav", "abc1234"), 1)  # unlanded carries a commit
    good &= run(row("g-card", ""), 1)                                      # empty status
    good &= run(row("h-card", "returned-unlanded no-landing-record"), 1)   # a measurement gap is not a reason                                      # empty status
    print("TEST_CHECK_RETURNED_LANDING_" + ("OK" if good else "FAILED"))
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main())
