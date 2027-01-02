#!/usr/bin/env python3
"""The acceptance-names-its-directory gate's own proof, and the probe that keeps its verdict word.

Three arms. The first is the probe main asked for on 2026-12-31: a packet that passes must leave a LAST LINE whose
verdict class the pusher recognises. The gate printed `ACCEPTANCE_NAMES_DIR ok=1 bad=0` - a count with no verdict
word - and bridge-prepush.sh refused a packet the gate had just passed, reading it as class=none. The class comes from
tools/verdict-class.sh, the same script the pusher reads, so this arm cannot drift from the thing it protects.

The second and third are the refusals: an acceptance section that names another packet's directory, and one that names
none at all.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = os.path.join(HERE, "check-acceptance-names-its-directory.py")
CLASS = os.path.join(HERE, "verdict-class.sh")
fails = 0


def packet(acceptance, cut="dia-20261228-0000"):
    """A packet directory whose name is a dated cut, with the acceptance section given.

    2027-01-02: the default cut is AFTER gatebase.CUT_RULE_FROM (2026-12-27). Before the baseline was added the fixture
    was dated 2026-01-01, which the gate now baselines - so the refusal arms below would have passed for the wrong
    reason and this proof would have gone on saying ok. A fixture that predates the rule cannot prove the rule.
    """
    d = tempfile.mkdtemp()
    p = os.path.join(d, "packets", cut, "card-under-test")
    os.makedirs(p)
    open(os.path.join(p, "TASK.md"), "w").write("# card-under-test\n\n## Acceptance\n\n" + acceptance + "\n")
    return d, p


def run(p):
    r = subprocess.run([sys.executable, GATE, p], capture_output=True, text=True)
    last = (r.stdout.strip().splitlines() or [""])[-1]
    cls = subprocess.run(["sh", CLASS, last], capture_output=True, text=True).stdout.strip()
    return r.returncode, last, cls, r.stdout


def arm(name, acceptance, want_rc, want_class, cut="dia-20261228-0000", want_text=None):
    global fails
    d, p = packet(acceptance, cut)
    try:
        rc, last, cls, out = run(p)
        ok = rc == want_rc and (want_class is None or cls != "none")
        if ok and want_text is not None:
            ok = want_text in out
        print("%-46s rc=%d class=%s %s" % (name, rc, cls, "ok" if ok else "FAIL"))
        if not ok:
            print("   last line: %s" % last[:160])
            fails += 1
    finally:
        shutil.rmtree(d, ignore_errors=True)


arm("a passing packet leaves a verdict token",
    "This packet is `packets/dia-20261228-0000/card-under-test` and its acceptance is written for that directory.",
    0, True)
arm("an acceptance naming another packet is refused",
    "This packet is `packets/dia-20250101-0000/some-other-card` and its acceptance is written for that directory.",
    1, None)
arm("an acceptance naming no packet is refused",
    "What decides this card: the bytes agree with the numbers.", 1, None)

# 2027-01-02 (main, 09:39): the two arms that make the baseline a measurement rather than an excuse. A card cut before
# the rule is counted and named on a line that is not red; a card cut after it is still refused. Without the second
# arm, "fixed" would mean "nothing is red any more", which is what a gate that excuses everything also says.
arm("a card cut before the rule is baselined, not refused",
    "What decides this card: the bytes agree with the numbers.", 0, True,
    cut="dia-20261221-1412", want_text="baselined=1")
arm("a card cut after the rule is still refused",
    "What decides this card: the bytes agree with the numbers.", 1, None,
    cut="dia-20261228-0000", want_text="baselined=0")

print("ACCEPTANCE_NAMES_DIR_TEST_%s fails=%d" % ("OK" if fails == 0 else "FAILED", fails))
sys.exit(0 if fails == 0 else 1)
