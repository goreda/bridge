#!/usr/bin/env python3
"""Round verification for docs/CROUPIER.tsv on goreda/bridge - the tree's copy.

Prints: commit, rows, placed (packets without a row), pulled (returns directories without a pulled mark), and the
wrong-sha count per repository.

This began life at /home/sandbox/work/verify.py, outside the versioned tree, which is the same failure in a quieter
form as a hook git never executes: the number it printed had a provenance nobody could look up, and a change to the
instrument left no trace in the history of the numbers it produced. If the round line is what gets quoted, the thing
that prints it belongs where its own changes are visible (main, 2026-12-23 11:57).

Moved here as its own commit, with nothing else changed in it, because moving an instrument and changing what it
prints in one commit is how a reader loses the ability to say which one moved the number.

The desk's copy at /home/sandbox/work/verify.py should be retired in favour of this one; two copies of one instrument
is the divergence this move exists to prevent.
"""
import subprocess, collections

BR = "/home/sandbox/work/bridge"
GOR = "/home/sandbox/work/gorav"
INS = "/home/sandbox/work/instinct"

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
with open(f"{BR}/docs/CROUPIER.tsv", encoding="utf-8") as f:
    f.readline()
    for line in f:
        if line.strip():
            rows.append(line.rstrip("\n").split("\t"))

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
for r in rows:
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


print(f"commit {_commit()} | rows {len(rows)} | packets {len(head_packets)} unrowed {len(placed)} | deliveries {len(head_deliveries)} unrowed {len(placed_deliveries)} | returns {len(ret_dirs)} unmarked {len(pulled)}")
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
# Rows with no state are counted, not interpreted. A DISPATCH row whose status cell is empty, or names only
# `invalid-packet`, records that a card exists without recording what became of it. That is an absence, not a
# state, and it gets its own column so the number stays honest without anyone deciding what those cards are
# (main, 2026-12-23 12:04: an empty status and invalid-packet are absences, and inventing a status for them is
# how a bookkeeping number becomes a lie).
def _nostate(r):
    cell = r[5].strip() if len(r) > 5 else ""
    return (not cell) or cell.startswith("invalid-packet")


_nstate = sum(1 for r in disp if _nostate(r))
_cards = {r[0] for r in disp}
_cards_live = {r[0] for r in disp if not _nostate(r)}
print(f"dispatch rows {len(disp)} checked {len(dspecs)} skipped {dskip} wrong {len(dwrong)} | rows with no state {_nstate} | cards with no state anywhere in DISPATCH {len(_cards) - len(_cards_live)} of {len(_cards)} | commit {_commit()}")
for d in dwrong[:20]:
    print("DISPATCH-STALE", *d)
