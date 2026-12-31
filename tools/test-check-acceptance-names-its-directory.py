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


def packet(acceptance):
    """A packet directory whose name is a dated cut, with the acceptance section given."""
    d = tempfile.mkdtemp()
    p = os.path.join(d, "packets", "dia-20260101-0000", "card-under-test")
    os.makedirs(p)
    open(os.path.join(p, "TASK.md"), "w").write("# card-under-test\n\n## Acceptance\n\n" + acceptance + "\n")
    return d, p


def run(p):
    r = subprocess.run([sys.executable, GATE, p], capture_output=True, text=True)
    last = (r.stdout.strip().splitlines() or [""])[-1]
    cls = subprocess.run(["sh", CLASS, last], capture_output=True, text=True).stdout.strip()
    return r.returncode, last, cls


def arm(name, acceptance, want_rc, want_class):
    global fails
    d, p = packet(acceptance)
    try:
        rc, last, cls = run(p)
        ok = rc == want_rc and (want_class is None or cls != "none")
        print("%-46s rc=%d class=%s %s" % (name, rc, cls, "ok" if ok else "FAIL"))
        if not ok:
            print("   last line: %s" % last[:160])
            fails += 1
    finally:
        shutil.rmtree(d, ignore_errors=True)


arm("a passing packet leaves a verdict token",
    "This packet is `packets/dia-20260101-0000/card-under-test` and its acceptance is written for that directory.",
    0, True)
arm("an acceptance naming another packet is refused",
    "This packet is `packets/dia-20250101-0000/some-other-card` and its acceptance is written for that directory.",
    1, None)
arm("an acceptance naming no packet is refused",
    "What decides this card: the bytes agree with the numbers.", 1, None)

print("ACCEPTANCE_NAMES_DIR_TEST_%s fails=%d" % ("OK" if fails == 0 else "FAILED", fails))
sys.exit(0 if fails == 0 else 1)
