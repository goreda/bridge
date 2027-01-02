#!/usr/bin/env python3
"""Check that every row in docs/feed/placed.tsv names a packet the bridge actually holds.

A placement is a claim that a card was put in front of a lab. Until 2026-12-19 that claim was
written by the cutter and never read back, so `in2-300` sat in `placed.tsv` with
`packets/dia-20261219-0413/in2-300` named and no such directory in the tree - a placed card the
bridge had no artifact for, which the queue then had to row or leave unrowed. Both answers are
wrong: a row for a packet that does not exist makes the queue lie, and leaving it unrowed makes the
rule-82 counter report a link nobody can close.

So the check is the desk's, not the cutter's: a row stands only while `git cat-file -e <ref>:<path>/SPEC.md`
or `git cat-file -e <ref>:<path>/TASK.md` succeeds. The card text carries one name per packet: SPEC.md on
cards cut from 2026-12-20 on, TASK.md on the older ones, and SPEC.md wins where a packet carries both. The ref is read from the command line (the caller fetches first), and the ref it checked is
printed, so a stale clone cannot silently pass or fail a row.

Usage:
    python3 tools/check-placed.py                    # check against origin/main
    python3 tools/check-placed.py --ref <sha>
    python3 tools/check-placed.py --prune            # drop rows with no packet, then re-check

A row whose card is marked `withdrawn` in `docs/DISPATCH.tsv` is not a placement any more, so it is
not looked up. The marker is the word `withdrawn` and nothing else in that cell: this check compares the cell for
equality, so a cell that says `withdrawn - because ...` is not a withdrawn row to the reader that matters. A
marker has to say to its reader exactly what the reader looks for. Then it is not looked up: the packet was removed on purpose, and demanding one would either keep a dead row alive
or hide a real missing packet behind a familiar number. Withdrawn rows are counted and printed apart.

A card that came back is closed, not withdrawn. When `RETURNS-1NS.md` or `RETURNS-IN2TINCT.md` carries a
row for the card and its ledger rows carry `pulled_at`, the packet was pulled and then removed on purpose,
and the row is counted apart as returned. Both pieces of evidence are required: a RETURNS row alone, or a
`pulled_at` alone, leaves the row a placement and a missing packet still fails it. A status label alone
stands in for neither, so a label cannot paint a run green.

A placement is a claim about an open card. `docs/CROUPIER.tsv` carries the same claim per file, and its
`placed_at` is the committer date of the commit that carries the bytes - so when a cleanup rewrites a
frozen packet's bytes the row is re-pinned, `placed_at` moves to today, and an old card reads as freshly
placed. Those rows carry `placement=historical re-pin` and are counted apart from the open placements:
the record stays, the number stays honest. The two counts are printed on one line.

Prints one line per row that fails:

    PLACED_NO_PACKET <card> <packet path> (no SPEC.md or TASK.md at <ref>)
    PLACED_WITHDRAWN <n> row(s) skipped, withdrawn in docs/DISPATCH.tsv
    PLACED_RETURNED <n> row(s) skipped, returned and pulled
    PLACED_NAMES spec=<n> task=<m>       # which card-text name each standing row was found by
    PLACED_HISTORICAL <n> row(s), <m> card(s): <cards>   # marked in docs/CROUPIER.tsv, not placements
    PLACED_OK <n> open + <m> historical, <bad> without a packet (ref <ref>)

Exit 0 only when every row that is not withdrawn has its packet.
"""
import argparse
import os
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('os').path.dirname(__import__('os').path.abspath(__file__))))
import gatebase  # noqa: E402
import sys

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLACED = os.path.join(ROOT, "docs", "feed", "placed.tsv")
DISPATCH = os.path.join(ROOT, "docs", "DISPATCH.tsv")
CROUPIER = os.path.join(ROOT, "docs", "CROUPIER.tsv")
COLS = ["card", "lab", "packet", "cut_ts", "post_sha256"]
HISTORICAL = "historical re-pin"


def read_tsv(path, cols):
    if not os.path.isfile(path):
        return []
    lines = open(path, encoding="utf-8").read().splitlines()
    if not lines:
        return []
    rows = []
    for ln in lines[1:]:
        if not ln.strip():
            continue
        cells = ln.split("\t")
        rows.append({c: (cells[i] if i < len(cells) else "") for i, c in enumerate(cols)})
    return rows


def write_tsv(path, cols, rows):
    out = ["\t".join(cols)]
    out += ["\t".join(r.get(c, "") for c in cols) for r in rows]
    open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")


def withdrawn_cards():
    """Cards marked withdrawn in the dispatch table: their packet is gone on purpose."""
    if not os.path.isfile(DISPATCH):
        return set()
    lines = open(DISPATCH, encoding="utf-8").read().splitlines()
    if not lines:
        return set()
    head = lines[0].split("\t")
    if "status" not in head:
        return set()
    status_i = head.index("status")
    out = set()
    for ln in lines[1:]:
        if not ln.strip():
            continue
        cells = ln.split("\t")
        if len(cells) > status_i and cells[status_i].strip() == "withdrawn":
            out.add(cells[0].strip())
    return out


RETURNS_FILES = ("RETURNS-1NS.md", "RETURNS-IN2TINCT.md")


def returned_pulled():
    """Cards that came back: a RETURNS row for the card, and pulled_at on its ledger rows.

    Both are required. A RETURNS row without a pull says the card was answered but the material was not
    taken, and a pull without a RETURNS row says material moved with nothing recording that the card came
    back; in either case the packet is still a placement and its absence is still a failure.
    """
    cards = set()
    for name in RETURNS_FILES:
        path = os.path.join(ROOT, name)
        if not os.path.isfile(path):
            continue
        for ln in open(path, encoding="utf-8").read().splitlines():
            s = ln.strip()
            if not s.startswith("| `"):
                continue
            cell = s.split("|")[1].strip().strip("`").strip()
            if cell:
                cards.add(cell)
    if not cards or not os.path.isfile(CROUPIER):
        return set()
    lines = open(CROUPIER, encoding="utf-8").read().splitlines()
    if not lines:
        return set()
    # 2027-01-02: the header is the first line that is neither blank nor a comment. docs/CROUPIER.tsv has carried a
    # 32-line DECLARATION block above its header since 2026-12-28, and reading lines[0] made this gate unable to open
    # the ledger at all - it printed STAMP_NO_COLUMNS against every column it asked for. The same rule now lives in
    # tools/place-row.py, which had the same defect on the write side.
    start = 0
    while start < len(lines) and (not lines[start].strip() or lines[start].lstrip().startswith("#")):
        start += 1
    head = lines[start].split("\t") if start < len(lines) else []
    if "card" not in head or "pulled_at" not in head:
        return set()
    ci, pi = head.index("card"), head.index("pulled_at")
    pulled = set()
    for ln in lines[start + 1:]:
        if not ln.strip() or ln.lstrip().startswith("#"):
            continue
        if not ln.strip():
            continue
        cells = ln.split("\t")
        if len(cells) <= max(ci, pi):
            continue
        if cells[ci].strip() and cells[pi].strip():
            pulled.add(cells[ci].strip())
    return cards & pulled


def historical_rows():
    """Rows in the croupier ledger marked as a re-pin of a frozen card, never a placement of an open one."""
    if not os.path.isfile(CROUPIER):
        print(f"PLACED_FAIL no ledger at {CROUPIER} - the historical re-pin count cannot be read")
        raise SystemExit(2)
    lines = open(CROUPIER, encoding="utf-8").read().splitlines()
    if not lines:
        print(f"PLACED_FAIL empty ledger at {CROUPIER} - a count of nothing is not a count")
        raise SystemExit(2)
    # 2027-01-02: the header is the first line that is neither blank nor a comment. docs/CROUPIER.tsv has carried a
    # 32-line DECLARATION block above its header since 2026-12-28, and reading lines[0] made this gate unable to open
    # the ledger at all - it printed STAMP_NO_COLUMNS against every column it asked for. The same rule now lives in
    # tools/place-row.py, which had the same defect on the write side.
    start = 0
    while start < len(lines) and (not lines[start].strip() or lines[start].lstrip().startswith("#")):
        start += 1
    head = lines[start].split("\t") if start < len(lines) else []
    if "placement" not in head:
        print(f"PLACED_FAIL {CROUPIER} has no placement column - the historical re-pin mark cannot be read")
        raise SystemExit(2)
    i = head.index("placement")
    out = []
    for ln in lines[start + 1:]:
        if not ln.strip() or ln.lstrip().startswith("#"):
            continue
        if not ln.strip():
            continue
        cells = ln.split("\t")
        if len(cells) > i and cells[i].strip() == HISTORICAL:
            out.append((cells[2], cells[0]))
    return out


CARD_TEXT_NAMES = ("SPEC.md", "TASK.md")


def packet_name(ref, packet):
    """Which card-text file the packet carries: SPEC.md first, then TASK.md, else None."""
    if not packet:
        return None
    for name in CARD_TEXT_NAMES:
        r = subprocess.run(["git", "-C", ROOT, "cat-file", "-e", f"{ref}:{packet}/{name}"],
                           capture_output=True, text=True)
        if r.returncode == 0:
            return name
    return None


def has_packet(ref, packet):
    return packet_name(ref, packet) is not None


def main(argv):
    _refused = git_depth.refuse_if_shallow("check-placed")
    if _refused:
        return _refused
    ap = argparse.ArgumentParser(description="every placed row names a packet that exists")
    ap.add_argument("--ref", default="origin/main", help="the base ref; resolved to a sha before anything is read")
    ap.add_argument("--prune", action="store_true",
                    help="remove rows whose packet is absent, then check again")
    a = ap.parse_args(argv)
    # A copy of this tool run from outside the repository derives a root that has no ledger, and
    # an empty read used to print PLACED_OK 0 row(s) - a silent green. Green is not green when the
    # thing it read was never there: say so and exit non-zero.
    if not os.path.isfile(PLACED):
        print(f"PLACED_FAIL no ledger at {PLACED} - run tools/check-placed.py from the "
              f"repository it belongs to")
        return 2
    # 2026-12-25 (main): this gate printed `(ref origin/main)` and, in a clone where that ref did not resolve, read
    # an empty tree, called 310 rows "without a packet" and exited 1 - a red about a base it never resolved. The ref
    # is resolved to a sha first and an unresolvable one is BASE_UNRESOLVED, not a count.
    try:
        base = gatebase.resolve(a.ref)
    except gatebase.BaseUnresolved as exc:
        return gatebase.refuse("check-placed.py", exc)
    rows = read_tsv(PLACED, COLS)
    if not rows:
        print(f"PLACED_FAIL {PLACED} holds no rows - an empty ledger is not a clean one")
        return 2
    gone = withdrawn_cards()
    kept = [r for r in rows if r["card"] not in gone]
    skipped = len(rows) - len(kept)
    if skipped:
        print(f"PLACED_WITHDRAWN {skipped} row(s) skipped, withdrawn in docs/DISPATCH.tsv")
    back = returned_pulled()
    if back:
        gone_home = [r for r in kept if r["card"] in back]
        if gone_home:
            kept = [r for r in kept if r["card"] not in back]
            print(f"PLACED_RETURNED {len(gone_home)} row(s) skipped, returned and pulled")
    names = {id(r): packet_name(base, r["packet"]) for r in kept}
    bad = [r for r in kept if names[id(r)] is None]
    for r in bad:
        print(f"PLACED_NO_PACKET {r['card']} {r['packet'] or '(no path)'} "
              f"(no SPEC.md or TASK.md at {base})")
    if a.prune and bad:
        keep = [r for r in kept if has_packet(base, r["packet"])]
        write_tsv(PLACED, COLS, keep)
        print(f"PLACED_PRUNED {len(rows) - len(keep)} row(s); {len(keep)} kept")
        rows, kept, bad = keep, keep, []
    hist = historical_rows()
    if hist:
        cards = sorted({c for c, _p in hist})
        print(f"PLACED_HISTORICAL {len(hist)} row(s), {len(cards)} card(s): {', '.join(cards)}")
    spec = sum(1 for r in kept if names[id(r)] == "SPEC.md")
    task = sum(1 for r in kept if names[id(r)] == "TASK.md")
    print(f"PLACED_NAMES spec={spec} task={task} (base {base})")
    # 2026-12-25 (main): this printed PLACED_OK on a run that then returned 1, so the verdict line and the exit code
    # disagreed. The line follows the exit now: a row without a packet is PLACED_RED.
    print((f"PLACED_RED {len(kept)} open + {len(hist)} historical, {len(bad)} without a packet (base {base})")
          if bad else
          (f"PLACED_OK {len(kept)} open + {len(hist)} historical, 0 without a packet (base {base})"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
