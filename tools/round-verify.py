#!/usr/bin/env python3
"""Round verification for docs/CROUPIER.tsv on goreda/bridge - the tree's copy.

Prints: commit, rows, placed (packets without a row), pulled (returns directories without a pulled mark), and the
wrong-sha count per repository.

This began life as a copy outside the versioned tree, which is the same failure in a quieter
form as a hook git never executes: the number it printed had a provenance nobody could look up, and a change to the
instrument left no trace in the history of the numbers it produced. If the round line is what gets quoted, the thing
that prints it belongs where its own changes are visible (main, 2026-12-23 11:57).

Moved here as its own commit, with nothing else changed in it, because moving an instrument and changing what it
prints in one commit is how a reader loses the ability to say which one moved the number.

The desk's older out-of-tree copy should be retired in favour of this one; two copies of one instrument
is the divergence this move exists to prevent.
"""
import os, re, subprocess, collections

# 2026-12-25: no default local working-copy path in a public repository. The three trees are named by the run
# (BRIDGE_REPO, GOR_REPO, INSTINCT_REPO); with any of them missing this prints a named refusal and measures nothing.
BR = os.environ.get("BRIDGE_REPO", "")
GOR = os.environ.get("GOR_REPO", "")
INS = os.environ.get("INSTINCT_REPO", "")
if not (BR and GOR and INS):
    print("ROUND_VERIFY_NOT_RUN no tree given (BRIDGE_REPO, GOR_REPO, INSTINCT_REPO name the three trees this reads), "
          "so no round was measured")
    raise SystemExit(2)

def git(repo, *args):
    p = subprocess.run(["git", "-C", repo] + list(args), capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {p.stderr.strip()[:120]}")
    return p.stdout

def tree_line(repo, label):
    """Name the tree this run measured, first, before any number. A count is only as good as the tree it came from."""
    try:
        sha = git(repo, "rev-parse", "HEAD").strip()
        dirty = git(repo, "status", "--porcelain").strip()
    except Exception as e:
        return f"tree {label} <unreadable: {str(e)[:80]}>"
    return f"tree {label} {sha} {'dirty' if dirty else 'clean'}"

print(tree_line(BR, "bridge"))

def batch_check(repo, specs):
    """specs: list of '<sha>:<path>' -> dict spec -> oid or None"""
    if not specs:
        return {}
    p = subprocess.run(["git", "-C", repo, "cat-file", "--batch-check"],
                       input="\n".join(specs) + "\n", capture_output=True, text=True)
    out = p.stdout.splitlines()
    res = {}
    for spec, line in zip(specs, out):
        parts = line.split()
        res[spec] = parts[0] if len(parts) == 3 and parts[1] in ("blob", "tree", "commit") else None
    return res

rows = []
row_lines = []
with open(f"{BR}/docs/CROUPIER.tsv", encoding="utf-8") as f:
    # 2027-01-02: the ledger carries a 32-line DECLARATION block above its header. This reader skipped one line and took
    # every other non-blank line as a row, so the block's own sentences became one-field rows and the tool died with
    # `IndexError: list index out of range` at the first `r[0], r[1]` - a traceback instead of a diagnosis, in a tool
    # nobody had wired into prepush. The header is the first line that is neither blank nor a comment, and the lines
    # above it are the file's, not the table's.
    for n, line in enumerate(f, start=1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        rows.append(line.rstrip("\n").split("\t"))
        row_lines.append(n)
if rows:
    rows = rows[1:]          # the header line itself
    row_lines = row_lines[1:]

head = {}
for line in git(BR, "ls-tree", "-r", "HEAD").splitlines():
    meta, path = line.split("\t", 1)
    head[path] = meta.split()[2]

head_packets = {p for p in head if p.startswith("packets/")}
head_deliveries = {p for p in head if p.startswith("deliveries/")}
rowed = {r[0] for r in rows}
placed = sorted(head_packets - rowed)
placed_deliveries = sorted(head_deliveries - rowed)

ret_dirs = {p.split("/")[1] for p in head if p.startswith("returns/") and p.count("/") >= 2}
marked = {r[0].split("/")[1] for r in rows if r[0].startswith("returns/") and len(r) > 4 and r[4].strip()}
pulled = sorted(ret_dirs - marked)

# group specs per repo
specs = {"bridge": [], "gorav": [], "instinct": []}
row_spec = {}
for r, rn in zip(rows, row_lines):
    if len(r) < 2:
        print("ROUND_VERIFY_BAD_ROW %s:%d has %d field(s); a row needs at least 2 (path, source repo@sha) and this "
              "one has %s" % (f"{BR}/docs/CROUPIER.tsv", rn, len(r), ", ".join(repr(c) for c in r)))
        raise SystemExit(2)
    path, src = r[0], r[1]
    if "@" not in src:
        continue
    repo_name, sha = src.rsplit("@", 1)
    short = repo_name.split("/")[-1]
    if short == "bridge":
        spec = f"{sha}:{path}"
    elif short == "gorav":
        spec = f"{sha}:{path}"
    elif short == "instinct":
        parts = path.split("/")
        if len(parts) < 3:
            continue
        spec = f"{sha}:docs/review/return-pulls/" + "/".join(parts[1:])
    else:
        continue
    if spec not in specs[short]:
        specs[short].append(spec)
    row_spec[(path, src)] = (short, spec)

# gorav rows: the bridge blob must exist somewhere in the named gorav tree (content-addressed)
gorav_blobs = {}
for spec in specs["gorav"]:
    sha = spec.split(":", 1)[0]
    if sha not in gorav_blobs:
        gorav_blobs[sha] = {l.split("\t", 1)[0].split()[2] for l in git(GOR, "ls-tree", "-r", sha).splitlines()}
res = {k: batch_check({"bridge": BR, "instinct": INS}[k], v) for k, v in specs.items() if k != "gorav"}
res["gorav"] = {}

wrong = collections.Counter()
replaced = collections.Counter()
skipped = collections.Counter()
detail = []
for r in rows:
    path, src = r[0], r[1]
    if "@" not in src:
        wrong["unparsed"] += 1; detail.append((path, src, "no repo@sha")); continue
    if (path, src) not in row_spec:
        wrong["unparsed"] += 1; detail.append((path, src, "unsupported repo")); continue
    short, spec = row_spec[(path, src)]
    have = head.get(path)
    if short == "gorav":
        sha = spec.split(":", 1)[0]
        if have is not None and have not in gorav_blobs.get(sha, set()):
            wrong["gorav"] += 1; detail.append((path, src, "blob not in named gorav tree"))
        continue
    want = res[short].get(spec)
    if want is None:
        # The row names a commit this clone cannot read. That is the shallow-history case: the tool did not look,
        # so it may not count the row as right or wrong (main, 2026-12-23 09:35).
        skipped[short] += 1; detail.append((path, src, "sha not readable in this clone"))
    elif have is not None and want != have:
        # A delivery row records what was placed. The bytes at HEAD differing from the bytes delivered is the
        # normal life of a file, not a defect: the row's own sha still carries what it delivered, so this is
        # counted as replaced-since and printed rather than failed (main, 2026-12-23 09:35).
        replaced[short] += 1; detail.append((path, src, "replaced since the row's sha"))

def _commit():
    """The commit this count was read at, printed beside it.

    Rule 12 says a number travels with what counted it; a rule that says it and a line that prints it are different
    things, and only one of them catches the message that quotes a count from a tree it did not measure (main,
    2026-12-23 11:54).
    """
    try:
        out = subprocess.run(["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True)
        return out.stdout.strip() or "unknown"
    except Exception:
        return "unknown"


print(f"commit {_commit()} | rows {len(rows)} | packets {len(head_packets)} unrowed {len(placed)} | deliveries {len(head_deliveries)} unrowed {len(placed_deliveries)} | returns {len(ret_dirs)} no_pull_evidence {len(pulled)}")
for d in placed_deliveries:
    print("DELIVERY-MISSING", d)
print("wrong sha: " + (" ".join(f"{k} {v}" for k, v in sorted(wrong.items())) if wrong else "bridge 0 gorav 0 instinct 0"))
# The three numbers side by side, so anyone reading this line and the checker can reconcile them without asking:
# wrong is a row whose path is not in the commit it names; replaced-since is a row whose delivered bytes are no
# longer at HEAD, which is what happens to every file somebody edits later; skipped is a row this clone could not
# read at all, which is a gap in what the tool could see and never a pass (main, 2026-12-23 09:35).
_all = ("bridge", "gorav", "instinct")
print("read at the row's own sha: wrong %s | changed-since, bytes at HEAD differ from the row's sha %s | skipped, sha not readable here %s"
      % (" ".join("%s %d" % (k, wrong[k]) for k in _all),
         " ".join("%s %d" % (k, replaced[k]) for k in _all),
         " ".join("%s %d" % (k, skipped[k]) for k in _all)))
for d in placed[:20]:
    print("PLACED-MISSING", d)
for d in pulled[:20]:
    print("PULLED-MISSING", d)
for d in detail[:20]:
    print("WRONG", *d)

# DISPATCH: each row's packet_commit must carry exactly HEAD's TASK.md for that card.
disp = []
with open(f"{BR}/docs/DISPATCH.tsv", encoding="utf-8") as f:
    f.readline()
    for line in f:
        if line.strip():
            disp.append(line.rstrip("\n").split("\t"))
dspecs = []
dskip = 0
for r in disp:
    card, pc = r[0], r[3]
    cand = [p for p in head if p.split("/")[-1] in ("TASK.md", "SPEC.md") and p.split("/")[-2] == card]
    if len(cand) != 1:
        dskip += 1
        continue
    dspecs.append((card, cand[0], pc))
dout = batch_check(BR, [f"{pc}:{p}" for _, p, pc in dspecs])
dwrong = []
for card, p, pc in dspecs:
    oid = dout.get(f"{pc}:{p}")
    if oid is None:
        dwrong.append((card, p, pc, "commit does not carry the path"))
    elif oid != head[p]:
        dwrong.append((card, p, pc, "packet_commit is stale"))
# Rows whose status cell is empty, or names only `invalid-packet`, are counted, not interpreted. They record
# that a card exists without recording what became of it, which is an absence and never a state to be filled in
# (main, 2026-12-23 12:04). The label says where the state actually lives, because a column called "no state"
# reads as 705 broken cards, and the point of the column is to stop a number being read as something it is not
# (main, 2026-12-23 12:22: DISPATCH records dispatches, the queue files carry state).
def _nostate(r):
    cell = r[5].strip() if len(r) > 5 else ""
    return (not cell) or cell.startswith("invalid-packet")


_nstate = sum(1 for r in disp if _nostate(r))
_cards = {r[0] for r in disp}
_cards_live = {r[0] for r in disp if not _nostate(r)}
print(f"dispatch rows {len(disp)} checked {len(dspecs)} skipped {dskip} wrong {len(dwrong)} | state held in the queue file, not in DISPATCH: {_nstate} rows, {len(_cards) - len(_cards_live)} of {len(_cards)} cards | commit {_commit()}")
for d in dwrong[:20]:
    print("DISPATCH-STALE", *d)


# Stopped in DISPATCH while the queue row is silent about it. This is a disagreement between two records, and it
# is counted rather than edited away: the queue file is the desk's narrative and not a state table, so appending
# the machine word would produce a record that reads like neither (main, 2026-12-23 12:22). If a lab asks why a
# card in the queue looks live, the DISPATCH row is the answer, and this line says how often that will come up.
_STOPPED = {"withdrawn", "dropped", "retired", "superseded"}

# The queue file speaks its own vocabulary for a closed card, and matching only the DISPATCH word read a real
# close as a silence: RETURNED against dropped, SUPERSEDED against withdrawn. A line that means "these seven
# words differ" gets read as "seven cards are broken", so the test is for any terminal state in the desk's
# words, and the label says what it measures (main, 2026-12-23 12:51).
_CLOSED_IN_QUEUE = re.compile(r"superseded|withdrawn|dropped|retired|closed|landed|returned|accepted"
                              r"|not a card|no landing target|invalid packet")


def _queue_silent(path):
    """Cards whose every DISPATCH row is stopped, against the queue row that names them.

    A card counts as stopped only when all of its rows are withdrawn, dropped, retired or superseded, so a card
    with one stopped row and one live row is not counted here. A card counts as silent when none of its stopped
    words appears in its queue row, which is the prose that speaks for it.
    """
    rows = {}
    try:
        with open(f"{BR}/{path}", encoding="utf-8") as f:
            for line in f:
                if not line.lstrip().startswith("|"):
                    continue
                m = re.match(r"\|\s*`([^`]+)`\s*\|", line)
                if m:
                    rows.setdefault(m.group(1).strip(), line.lower())
    except OSError:
        return None
    by_card = {}
    for r in disp:
        cell = r[5].strip() if len(r) > 5 else ""
        word = cell.split()[0].strip(';,"').strip() if cell else ""
        by_card.setdefault(r[0], set()).add(word)
    stopped = silent = 0
    for card, words in by_card.items():
        if not words or not words <= _STOPPED:
            continue
        text = rows.get(card)
        if text is None:
            continue
        stopped += 1
        if not _CLOSED_IN_QUEUE.search(text):
            silent += 1
    return silent, stopped


_lns = _queue_silent("QUEUE-1NS.md")
_in2 = _queue_silent("QUEUE-IN2TINCT.md")
print("queue vs DISPATCH: stopped in DISPATCH while the queue row names no terminal state: %s | commit %s"
      % (" | ".join("%s %s" % (lab, "unreadable" if v is None else "%d of %d" % v)
                    for lab, v in (("1ns", _lns), ("in2", _in2))), _commit()))
