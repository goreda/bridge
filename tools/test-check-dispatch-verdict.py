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
  7. a yes row in a clone, ref unresolvable            -> rc 1, LANDING_VERIFIED_UNRESOLVABLE, own_history=yes;
     in a clone that CANNOT answer (shallow, no object set) -> NOT_MEASURED with its reason, never FAIL
  8. the same row with no .git under it                -> rc 3, NOT_MEASURABLE reason=no-git-history, never RED
  9. a cell finding in a tree with no history           -> still rc 1 RED: the reason word is not a blanket silence
 10. a queued card_file that agrees with the blob       -> rc 0, `card_file recomputed=... cell=... match=yes`
 11. the queue names the earlier commit of the file     -> rc 1, CARD_FILE_QUEUE_MISMATCH, with that commit's bytes
 12. the cell's byte count is not the blob's            -> rc 1, CARD_FILE_QUEUE_MISMATCH
 13. the size agrees, the line count does not           -> rc 1, CARD_FILE_QUEUE_MISMATCH
 14. a size and a line count with no queue              -> rc 1, CARD_FILE_NO_QUEUE
 15. a well-formed commit in no object set              -> rc 1, CARD_FILE_QUEUE_NO_BLOB
 16. a hex beside the queue in the same cell            -> rc 1, CELL_HEX: the mask is a pin position, not a cell
 17. the card is filed in another repository of the object set -> rc 0, match=yes: measured, not called missing
     (this is the shape the four gorav rows need: their cards live in goreda/instinct and the table in goreda/bridge)
 18. the same row with that repository left out of the set     -> rc 0, match=n/a reason=path-not-in-this-object-set,
     counted as card_file_na=1: not measured here, and never a pass
 19. the queue names a commit from before the card existed     -> rc 1, CARD_FILE_QUEUE_NO_BLOB: the object set carries
     the path at HEAD and not at that commit, so the queue is wrong and the row is a finding

Arms 11-15 print the gate's own finding line under a `RED` prefix, so the four negative arms (wrong commit, wrong byte
count, wrong line count, missing queue) are read in the run output instead of being asserted in a comment.

Usage: tools/test-check-dispatch-verdict.py
"""
import hashlib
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
not_measured = 0
CHECKS = [0]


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


def run(rows, cwd=None, extra=()):
    """Run the gate over a fixture.

    cwd: where the gate runs, which decides the OBJECT SET it can answer from. HERE is a clone and can resolve a
         landing commit; a fresh temp dir carries no .git, which is the export case the tarball measured on
         2026-12-31 (findings=0 in the clone, findings=3 from `git archive`).
    extra: columns appended to the header, for the probes that need one the minimal fixture does not carry (`build`).
    """
    d = tempfile.mkdtemp()
    p = os.path.join(d, "DISPATCH.tsv")
    open(p, "w", encoding="utf-8").write("\t".join(list(COLS) + list(extra)) + "\n" + "\n".join(rows) + "\n")
    r = subprocess.run([sys.executable, GATE, "--dispatch", p, "--baseline", os.path.join(d, "none.txt")],
                       capture_output=True, text=True, cwd=cwd or HERE)
    shutil.rmtree(d, ignore_errors=True)
    return r.returncode, r.stdout + r.stderr


def arm(name, ok, detail=""):
    global fails
    CHECKS[0] += 1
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

# THE OBJECT SET IS PART OF THE VERDICT (main, 2026-12-31). `landing_verified=yes` asks whether a landing is visible
# in THIS repository, and the answer comes out of the local object store. Run from `git archive` there is no store, and
# the same three rows that read findings=0 in a clone read DISPATCH_VERDICT_RED findings=3 - a red against rows the
# run never measured. Both directions are arms here: the export must say it could not measure and exit 3, and the same
# row in the clone must still be red, or the first arm would have bought the second one's silence.
def _with_verified(line, value):
    parts = line.split("\t")
    parts[COLS.index("landing_verified")] = value
    return "\t".join(parts)


_yes = _with_verified(row("object-set-arm", "landed", ""), "yes")
rc, out = run([_yes])
# 2027-01-01 (main, after the 1ns seat met it twice in one night): this arm went red twice and both times the cause
# was the ENVIRONMENT, not the tree - a shallow clone and a tar export. A shallow clone cannot answer "does this ref
# resolve", so the arm must say it could not measure, not that the gate is red: otherwise the next person runs it in a
# shallow clone, reads "gate red", and either distrusts a true red or believes a false one. rc=3 with reason=shallow or
# object_set=NONE is NOT_MEASURED here - counted apart, printed with its reason, and it does not touch fails.
_arm7 = "a yes row with no resolvable ref is red in a clone"
if rc == 1 and "LANDING_VERIFIED_UNRESOLVABLE" in out and "own_history=yes" in out:
    arm(_arm7, True)
elif rc == 3 and ("reason=shallow" in out or "object_set=NONE" in out or "DISPATCH_VERDICT_NOT_MEASURABLE" in out):
    not_measured += 1
    print("NOT_MEASURED %s: the clone cannot answer the question (%s) - a question this tree cannot answer is not a "
          "red and it is not a pass" % (_arm7, ", ".join(t for t in ("reason=shallow", "object_set=NONE",
                                                                    "DISPATCH_VERDICT_NOT_MEASURABLE") if t in out)))
else:
    arm(_arm7, False, "rc=%d %s" % (rc, out[-300:]))

_no_git = tempfile.mkdtemp()
try:
    rc, out = run([_yes], cwd=_no_git)
finally:
    shutil.rmtree(_no_git, ignore_errors=True)
arm("the same row in a tree with no git history is not measured, not red",
    rc == 3 and "DISPATCH_VERDICT_NOT_MEASURABLE" in out and "reason=no-git-history" in out
    and "DISPATCH_VERDICT_RED" not in out and "own_history=no" in out,
    "rc=%d %s" % (rc, out[-300:]))

# The other direction: the reason word may not become a blanket silence. A finding that does not come out of the
# object store - a hex fragment published in a cell - is still red in a tree with no history, or the fix would have
# bought the whole gate's quiet.
_no_git2 = tempfile.mkdtemp()
try:
    rc, out = run([row("c7", "superseded", "superseded by the commit 'a subject long enough to quote' at 6d35bfefb; "
                                            "lever tools/test-gatebase.py")], cwd=_no_git2)
finally:
    shutil.rmtree(_no_git2, ignore_errors=True)
arm("a content finding is still red with no git history",
    rc == 1 and "CELL_HEX" in out and "DISPATCH_VERDICT_RED" in out, "rc=%d %s" % (rc, out[-300:]))

# The `run=` pin position, probed in both directions main asked for (2027-01-01). The exemption exists because
# check-landed-built refuses a green that does not name its run, and CELL_HEX refused the same cell for carrying it. A
# mask that is a position must not become a mask that is a licence: a hex anywhere else in the cell is still refused,
# and a cell that makes no green claim gets no mask at all.
def _row_with_build(card, status, reason, build):
    cells = dict.fromkeys(list(COLS) + ["build"], "")
    cells.update({'card': card, 'status': status, 'verdict_source': reason, 'cleared_by': 'desk',
                  'cleared_at': '2026-12-25T14:00:00+03:00', 'dispatched_at': '2026-12-25T14:00:00+03:00',
                  'build': build})
    return "\t".join(cells[c] for c in list(COLS) + ["build"])


_lever = "superseded by the commit 'a subject long enough to quote' at 6d35bfefb; lever tools/test-gatebase.py"
rc, out = run([_row_with_build("p1", "superseded", _lever,
                               "green run=deadbeefdeadbeefdeadbeefdeadbeefdeadbeef and see "
                               "feedfacefeedfacefeedfacefeedfacefeedface in the log")], extra=["build"])
arm("a green cell's run pin is exempt and a second hex in the same cell is still refused",
    rc == 1 and "CELL_HEX" in out and "DISPATCH_VERDICT_RED" in out, "rc=%d %s" % (rc, out[-400:]))

rc, out = run([_row_with_build("p2", "superseded", _lever,
                               "see run=deadbeefdeadbeefdeadbeefdeadbeefdeadbeef")], extra=["build"])
arm("a build cell that makes no green claim gets no mask, so the hex is refused",
    rc == 1 and "CELL_HEX" in out and "DISPATCH_VERDICT_RED" in out, "rc=%d %s" % (rc, out[-400:]))

# THE card_file QUEUE (main, 2027-01-01 15:56, OWED 32). The cell was text: at 52b9e4603, 4 of its 8 non-empty cells
# carried a path, a byte size and a line count together (the other 4 carried a path and a byte count, or only a path),
# and no tool read any of them, in a column that looked structural. The gate now opens the blob at the queued commit and compares.
# Six ways of being wrong, each its own fixture, plus the control - and every arm asserts a DERIVED value (the size,
# the line count, the sha256 of the bytes this test wrote), never a literal the broken version would also print: an arm
# that only asserts `match=no` passes on a gate that never opened a blob.
def _git(d, *args):
    subprocess.run(['git', '-C', d, '-c', 'user.email=t@example.invalid', '-c', 'user.name=t'] + list(args),
                   check=True, capture_output=True)


CF_PATH = 'docs/cards/x.md'
CF_V1 = 'first version of the card\nit has two lines\n'
CF_V2 = 'first version of the card\nit has three lines now\nand a third\n'


def _queue_repo(root):
    """The card at two versions, so 'the wrong commit' has bytes to be wrong about."""
    d = os.path.join(root, 'repo')
    os.makedirs(os.path.join(d, 'docs', 'cards'))
    _git(d, 'init', '-q')
    open(os.path.join(d, CF_PATH), 'w', encoding='utf-8').write(CF_V1)
    _git(d, 'add', '-A')
    _git(d, 'commit', '-q', '-m', 'v1')
    v1 = subprocess.run(['git', '-C', d, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    open(os.path.join(d, CF_PATH), 'w', encoding='utf-8').write(CF_V2)
    _git(d, 'add', '-A')
    _git(d, 'commit', '-q', '-m', 'v2')
    v2 = subprocess.run(['git', '-C', d, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    return d, v1, v2


def _run_queued(repo, cell):
    cells = dict.fromkeys(COLS, "")
    cells.update({'card': 'card-x', 'status': 'cut', 'card_file': cell})
    p = os.path.join(repo, 'docs', 'DISPATCH.tsv')
    open(p, 'w', encoding='utf-8').write("\t".join(COLS) + "\n" + "\t".join(cells[c] for c in COLS) + "\n")
    r = subprocess.run([sys.executable, GATE, '--dispatch', p, '--baseline', os.path.join(repo, 'none.txt'),
                        '--tree-path', repo], capture_output=True, text=True, cwd=repo)
    return r.returncode, r.stdout + r.stderr


def _run_queued_trees(trees, dispatch_tree, cell):
    """The row in one tree and the card in another: --tree-path is repeatable and the object set is the whole list."""
    cells = dict.fromkeys(COLS, "")
    cells.update({'card': 'card-x', 'status': 'cut', 'card_file': cell})
    p = os.path.join(dispatch_tree, 'DISPATCH.tsv')
    open(p, 'w', encoding='utf-8').write("\t".join(COLS) + "\n" + "\t".join(cells[c] for c in COLS) + "\n")
    args = [sys.executable, GATE, '--dispatch', p, '--baseline', os.path.join(dispatch_tree, 'none.txt')]
    for t in trees:
        args += ['--tree-path', t]
    r = subprocess.run(args, capture_output=True, text=True, cwd=dispatch_tree)
    return r.returncode, r.stdout + r.stderr


def _tree(root, name, files):
    d = os.path.join(root, name)
    os.makedirs(d)
    _git(d, 'init', '-q')
    for rel, text in files.items():
        fp = os.path.join(d, rel)
        os.makedirs(os.path.dirname(fp) or d, exist_ok=True)
        open(fp, 'w', encoding='utf-8').write(text)
    _git(d, 'add', '-A')
    _git(d, 'commit', '-q', '-m', name)
    sha = subprocess.run(['git', '-C', d, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
    return d, sha


def _show_red(label, out):
    """The gate's own finding line for a negative arm. Not a summary written afterwards: the gate's sentence."""
    for ln in out.splitlines():
        if 'CARD_FILE_' in ln:
            print('RED   %s: %s' % (label, ln))


_cf_tmp = tempfile.mkdtemp(prefix='card-file-queue-')
try:
    _repo, _v1, _v2 = _queue_repo(_cf_tmp)
    _size, _lines = len(CF_V2.encode()), CF_V2.count('\n')
    _sha = hashlib.sha256(CF_V2.encode()).hexdigest()
    _v1size = len(CF_V1.encode())

    def _cell(size, lines, commit, extra=''):
        return '%s, %d B, %d lines%s @ %s' % (CF_PATH, size, lines, extra, commit)

    rc, out = _run_queued(_repo, _cell(_size, _lines, _v2))
    arm("a queued card_file that agrees with the blob is green, and the line carries the recomputed sha256",
        rc == 0 and 'DISPATCH_VERDICT_OK' in out and 'match=yes' in out
        and ('recomputed=size=%d,lines=%d,sha256=%s' % (_size, _lines, _sha)) in out,
        "rc=%d %s" % (rc, out[-300:]))

    rc, out = _run_queued(_repo, _cell(_size, _lines, _v1))
    arm("the queue names the earlier commit of the same file: RED, with the bytes that commit carries",
        rc == 1 and 'CARD_FILE_QUEUE_MISMATCH' in out and 'match=no' in out
        and ('recomputed=size=%d,lines=%d' % (_v1size, CF_V1.count('\n'))) in out,
        "rc=%d %s" % (rc, out[-300:]))
    _show_red('wrong commit', out)

    rc, out = _run_queued(_repo, _cell(_size + 7, _lines, _v2))
    arm("the cell's byte count is not the blob's: RED",
        rc == 1 and 'CARD_FILE_QUEUE_MISMATCH' in out
        and ('cell=size=%d,lines=%d' % (_size + 7, _lines)) in out
        and ('recomputed=size=%d,lines=%d' % (_size, _lines)) in out,
        "rc=%d %s" % (rc, out[-300:]))
    _show_red('wrong byte count', out)

    rc, out = _run_queued(_repo, _cell(_size, _lines + 1, _v2))
    arm("the size agrees and the line count does not: still RED, because a check that stops at the first field it "
        "compared is how a line count nobody reads stays wrong",
        rc == 1 and 'CARD_FILE_QUEUE_MISMATCH' in out
        and ('cell=size=%d,lines=%d' % (_size, _lines + 1)) in out,
        "rc=%d %s" % (rc, out[-300:]))
    _show_red('wrong line count', out)

    rc, out = _run_queued(_repo, '%s, %d B, %d lines' % (CF_PATH, _size, _lines))
    arm("a size and a line count with no queue: RED, because nothing measures a sentence",
        rc == 1 and 'CARD_FILE_NO_QUEUE' in out, "rc=%d %s" % (rc, out[-300:]))
    _show_red('missing queue', out)

    rc, out = _run_queued(_repo, _cell(_size, _lines, 'a' * 40))
    arm("a well-formed commit in no object set this gate was given: RED",
        rc == 1 and 'CARD_FILE_QUEUE_NO_BLOB' in out, "rc=%d %s" % (rc, out[-300:]))
    _show_red('commit not in this object set', out)

    rc, out = _run_queued(_repo, _cell(_size, _lines, _v2, extra=', taken at deadbeef01'))
    arm("a hex beside the queue in the same cell is still CELL_HEX: the mask is a pin position, not a cell",
        rc == 1 and 'CELL_HEX' in out and 'taken at deadbeef' in out, "rc=%d %s" % (rc, out[-300:]))

    # 2027-01-02: the four gorav card rows are filed in goreda/instinct while the table is in goreda/bridge, so the
    # object set has to be able to answer about a path that lives in another repository - and has to say so, not
    # refuse, when that repository is not among the clones this machine has.
    _d1, _ = _tree(_cf_tmp, 'dispatch-tree', {'README': 'the table lives here, the card does not\n'})
    _d2, _z = _tree(_cf_tmp, 'card-home', {'README': 'the card home, before the card\n'})
    os.makedirs(os.path.join(_d2, 'docs', 'cards'), exist_ok=True)
    open(os.path.join(_d2, CF_PATH), 'w', encoding='utf-8').write(CF_V2)
    _git(_d2, 'add', '-A')
    _git(_d2, 'commit', '-q', '-m', 'the card')
    _a = subprocess.run(['git', '-C', _d2, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()

    rc, out = _run_queued_trees([_d1, _d2], _d1, _cell(_size, _lines, _a))
    arm("a card filed in another repository of the object set is measured, not called missing",
        rc == 0 and 'match=yes' in out and 'card_file_ok=1' in out and 'card_file_na=0' in out,
        "rc=%d %s" % (rc, out[-300:]))

    rc, out = _run_queued_trees([_d1], _d1, _cell(_size, _lines, _a))
    arm("the same row with that repository left out of the set is not measured, and the line says which scope could "
        "not read it",
        rc == 0 and 'match=n/a reason=path-not-in-this-object-set' in out and 'card_file_na=1' in out,
        "rc=%d %s" % (rc, out[-300:]))

    rc, out = _run_queued_trees([_d1, _d2], _d1, _cell(_size, _lines, _z))
    arm("the queue names a commit from before the card existed: RED, because this set carries the path at HEAD",
        rc == 1 and 'CARD_FILE_QUEUE_NO_BLOB' in out, "rc=%d %s" % (rc, out[-300:]))
    _show_red('path not at the queued commit', out)
finally:
    shutil.rmtree(_cf_tmp, ignore_errors=True)

print("checks=%d fails=%d not_measured=%d" % (CHECKS[0], fails, not_measured))
print("SELFTEST_OK" if fails == 0 else "SELFTEST_FAILED")
sys.exit(1 if fails else 0)