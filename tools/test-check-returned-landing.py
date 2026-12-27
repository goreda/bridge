#!/usr/bin/env python3
"""The checker's own negative test: a returned row with a hole must go red.

2026-12-27 (the desk): the header below gained `landing_verified`. Without it every row read the cell as empty, so a
correct `landed` row was refused and the test had been red on the tip since the landing column arrived - a test that
asserts a header the gate no longer reads is testing the old contract, not this one. Two expectations also encoded the
pre-2026-12-25 rule that `returned` must fill landing_commit, integrator and target_tree; that requirement was removed
because a returned row that has not landed cannot name a landing, so those cases now expect green.
"""
import pathlib
import subprocess
import sys
import tempfile

CHECK = pathlib.Path(__file__).with_name("check-returned-landing.py")
HEAD = ("card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\treturn_kind"
        "\tintegrator\ttarget_tree\tlanding_commit\tlanding_verified\tverified_at\tarms_present\tpin_update\n")


def row(card, status, integrator="", tree="", commit="", ver=""):
    return f"{card}\tin2\t2026-12-23\tabc\t\t{status}\t\timplement\t{integrator}\t{tree}\t{commit}\t{ver}\t\t\t\n"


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
    # a landed row is backed by a verification record, and both record kinds are green: `yes` when the landing is
    # visible in this repository, `recorded` when its record lives in the product repository and the debt file names it
    good &= run(row("a-card", "landed", "in2", "gorav", "3788b9d7", "yes"), 0)
    good &= run(row("a-card", "landed", "in2", "gorav", "3788b9d7", "recorded"), 0)
    good &= run(row("a-card", "landed", "in2", "gorav", "", "unmeasured"), 0)   # counted, printed, not a finding
    good &= run(row("a-card", "landed", "in2", "gorav", "3788b9d7", ""), 1)     # landed with no verification record
    good &= run(row("b-card", "returned-unlanded awaiting-tree"), 0)
    good &= run(row("b-card", "returned-unlanded awaiting-us"), 0)
    good &= run(row("b-card", "returned-unlanded in-repair"), 0)
    good &= run(row("c-card", "returned", "in2", "gorav", "", "no"), 0)         # returned: no landing fields required
    good &= run(row("c-card", "returned", "in2", "gorav", "", "yes"), 1)        # a returned row has not landed
    good &= run(row("d-card", "returned", "in2", "gorav", "3788b9d7", "no"), 1)  # returned carries a landing commit
    good &= run(row("e-card", "returned-unlanded", "in2", "gorav", ""), 1)      # unlanded, no reason
    good &= run(row("f-card", "returned-unlanded x", "in2", "gorav", "abc1234"), 1)  # unlanded carries a commit
    good &= run(row("g-card", ""), 1)                                          # empty status
    good &= run(row("h-card", "returned-unlanded no-landing-record"), 1)       # a measurement gap is not a reason
    print("TEST_CHECK_RETURNED_LANDING_" + ("OK" if good else "FAILED"))
    return 0 if good else 1


if __name__ == "__main__":
    sys.exit(main())
