#!/usr/bin/env python3
"""test-check-dispatch-verdict.py - can the superseded rule tell a closure from an open item?

main, 2026-12-29 11:14: `superseded` is a closure and has to carry one - the reason quotes the commit's SUBJECT LINE
and names a lever. Code in the tree with no lever is `superseded-unlevered`: it passes and it is counted, because an
open item must not wear a closure's word. And the hex rule keeps its narrow exemption: a date token in a path is not a
commit id.

Arms, all built on a minimal 23-column DISPATCH fixture:

  1. superseded + quoted subject + lever path          -> rc 0
  2. superseded + quoted subject, no lever             -> rc 1, SUPERSEDED_WITHOUT_LEVER
  3. superseded + lever, no quoted subject             -> rc 1, SUPERSEDED_WITHOUT_LEVER
  4. superseded-unlevered, bare reason                 -> rc 0, counted as superseded_unlevered=1
  5. a closed-before-the-cutoff superseded row         -> rc 0, counted as superseded_grandfathered=1
  6. a path carrying a date token, and a bare sha      -> the path passes CELL_HEX, the sha does not

Usage: tools/test-check-dispatch-verdict.py
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = os.path.join(HERE, "check-dispatch-verdict.py")
COLS = ['card', 'lab', 'dispatched_at', 'packet_commit', 'superseded_packet_commit', 'status', 'verdict_source',
        'return_kind', 'integrator', 'target_tree', 'landing_commit', 'landing_verified', 'verified_at',
        'arms_present', 'pin_update', 'cleared_by', 'cleared_at', 'clearance', 'file_owner', 'card_file',
        'acceptance', 'not_run', 'baseline']
fails = 0


def row(card, status, reason, cleared_at="2026-12-29T11:20:00+03:00"):
    cells = dict.fromkeys(COLS, "")
    cells.update({'card': card, 'status': status, 'verdict_source': reason, 'cleared_by': 'desk',
                  'cleared_at': cleared_at, 'dispatched_at': '2026-12-25T14:00:00+03:00'})
    return "\t".join(cells[c] for c in COLS)


def row_short(card, status, drop="landing_verified", split=None):
    """A row whose WIDTH differs from the header's, in the two directions a real row goes wrong.

    drop:  a middle column removed -> every later cell is one to the left (measured 2026-12-31 02:44: a `returned` row
           with landing_verified absent had its acceptance cell read as `0`, the value of not_run).
    split: a cell carrying a tab -> one cell becomes two and everything after it moves right.
    """
    cells = dict.fromkeys(COLS, "")
    cells.update({'card': card, 'status': status, 'dispatched_at': '2026-12-25T14:00:00+03:00'})
    out = [cells[c] for c in COLS if drop is None or c != drop]
    if split:
        out = [c.replace(split, split + "\t") for c in out]
    return "\t".join(out)


def run(rows):
    d = tempfile.mkdtemp()
    p = os.path.join(d, "DISPATCH.tsv")
    open(p, "w", encoding="utf-8").write("\t".join(COLS) + "\n" + "\n".join(rows) + "\n")
    r = subprocess.run([sys.executable, GATE, "--dispatch", p, "--baseline", os.path.join(d, "none.txt")],
                       capture_output=True, text=True, cwd=HERE)
    shutil.rmtree(d, ignore_errors=True)
    return r.returncode, r.stdout + r.stderr


def arm(name, ok, detail=""):
    global fails
    print(("OK   %s" % name) if ok else ("FAIL %s: %s" % (name, detail)))
    if not ok:
        fails += 1


GOOD = "superseded by the commit 'gates: a base that cannot resolve is red with no count'; lever tools/test-gatebase.py"
rc, out = run([row("c1", "superseded", GOOD)])
arm("superseded with a quoted subject and a lever path passes", rc == 0, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([row("c2", "superseded", "superseded by the commit 'gates: a base that cannot resolve is red'")])
arm("superseded with a quoted subject and no lever is red",
    rc == 1 and "SUPERSEDED_WITHOUT_LEVER" in out, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([row("c3", "superseded", "superseded; the lever is tools/test-gatebase.py")])
arm("superseded with a lever and no quoted subject is red",
    rc == 1 and "SUPERSEDED_WITHOUT_LEVER" in out, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([row("c4", "superseded-unlevered", "code is in the tree, no lever found")])
arm("superseded-unlevered passes and is counted",
    rc == 0 and "superseded_unlevered=1" in out, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([row("c5", "superseded", "no subject and no lever", cleared_at="2026-12-20T10:00:00+03:00")])
arm("a row closed before the cutoff is counted, not failed",
    rc == 0 and "superseded_grandfathered=1" in out, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([row("c6", "superseded", "superseded by the commit 'a subject long enough to quote'; lever "
                                          "packets/dia-20261225-0801/x/run.sh")])
arm("a path carrying a date token is not a commit id", rc == 0, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([row("c7", "superseded", "superseded by the commit 'a subject long enough to quote' at 6d35bfefb; "
                                          "lever tools/test-gatebase.py")])
arm("a bare commit id in a published cell is still CELL_HEX",
    rc == 1 and "CELL_HEX" in out, "rc=%d %s" % (rc, out[-300:]))

# 2026-12-31 (main, 02:44): the row's width against the header's. A `returned` row is the arm that matters, because
# no other rule fires on it - it passed both this gate and check-landed-claims at 02:44 with a cell missing.
# the fixture header is len(COLS) wide; the real table's is 25. The arm asks for the two numbers, not for a literal.
SHORT = "ROW_SHORT cells=%d of %d" % (len(COLS) - 1, len(COLS))
WIDE = "ROW_SHORT cells=%d of %d" % (len(COLS) + 1, len(COLS))
rc, out = run([row_short("s1", "returned")])
arm("a row one cell short is red, and says both numbers",
    rc == 1 and SHORT in out and "findings=0" not in out,
    "rc=%d %s" % (rc, out[-300:]))
arm("a short row is not counted as closed",
    "closed=0" in out and "row_short=1" in out, out[-300:])

rc, out = run([row("s2", "returned", "")])
arm("the same row at the header's width passes",
    rc == 0 and "closed=1" in out and "row_short=0" in out, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([row_short("s3", "returned", drop=None, split="2026-12-25")])
arm("a cell carrying a tab widens the row and is the same finding",
    rc == 1 and WIDE in out, "rc=%d %s" % (rc, out[-300:]))

# A PIN COLUMN MAY DECLARE WHAT ITS MESSAGE DOES NOT SAY (main, 2026-12-31 11:29). Two forms, and a bare one that
# stays a finding: a gate that learns a word must not stop refusing the word with nothing behind it.
def _with_pin(line, value):
    parts = line.split("\t")
    parts[COLS.index("packet_commit")] = value
    return "\t".join(parts)


_sixty = "a" * 40
rc, out = run([_with_pin(row("declared-unnamed", "cut", "measured rc=0"), "packet=%s unnamed" % _sixty)])
arm("a pin cell may declare packet=<40hex> unnamed", rc == 0, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([_with_pin(row("declared-none", "cut", "measured rc=0"), "no-packet:no directory under packets/, withdrawn")])
arm("a pin cell may declare no-packet:<reason>", rc == 0, "rc=%d %s" % (rc, out[-300:]))

rc, out = run([_with_pin(row("declared-bare", "cut", "measured rc=0"), "no-packet:")])
arm("a bare no-packet: with no reason is still a finding", rc == 1 and "PIN_SHAPE" in out,
    "rc=%d %s" % (rc, out[-300:]))

print("checks=%d fails=%d" % (13, fails))
print("SELFTEST_OK" if fails == 0 else "SELFTEST_FAILED")
sys.exit(1 if fails else 0)
