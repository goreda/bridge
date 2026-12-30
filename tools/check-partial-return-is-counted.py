#!/usr/bin/env python3
"""A returned row says a return exists; it does not say the card is answered.

The word `returned` reads as "this card came back", and a reader who stops at the status column
takes a partial return for a closed one. On 2026-12-30 that happened three times in one day. The
information was already in the row - `acceptance`, `not_run` - but nothing made a reader look, and
nothing failed when they did not.

So the count travels beside the status word, in the status cell itself, where the reader is already
looking:

    returned-bytes-lost-after-delivery partial(5)

and it is not allowed to be invented. The number must come from the return's own record: the
RETURNS-<lab>.md row for that card carries `PARTIAL open=<n>` in its state cell, and the DISPATCH
status cell must carry `partial(<n>)` with the same n.

  returned row + PARTIAL record + no partial()        -> RED  (a partial return wearing a closed word)
  returned row + PARTIAL record + partial() different -> RED  (two numbers, one card)
  returned row + PARTIAL record + no open= in record  -> RED  (the count has no source)
  returned row + no PARTIAL record + partial()        -> RED  (a count with no return behind it)
  anything else                                       -> not this gate's business

Usage: check-partial-return-is-counted.py [--dispatch PATH] [--returns PATH ...]
Exit 0 green, 1 red, 2 a file that could not be read.
"""
import argparse
import pathlib
import re
import sys

PARTIAL_TOKEN = re.compile(r"partial\((\d+|unknown)\)")
OPEN_FIELD = re.compile(r"\bopen=(\d+)\b")
# 2026-12-30 (main): a record may name the absence of a count instead of leaving a silent gap:
# `open=unknown reason=<text>`. It is a value that says what it does not have, so it passes and is
# counted in its own bucket; a bare `open=unknown` with no reason, and a record with neither, stay red.
OPEN_UNKNOWN = re.compile(r"\bopen=unknown\s+reason=([^|;]+)")


def read_tsv(path):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    lines = [l for l in text.split("\n") if l.strip()]
    head = lines[0].split("\t")
    return head, [l.split("\t") for l in lines[1:]]


def returns_records(paths):
    """card -> (partial, open_count) from every RETURNS-<lab>.md row that names the card."""
    out = {}
    for path in paths:
        p = pathlib.Path(path)
        if not p.exists():
            continue
        for line in p.read_text(encoding="utf-8").split("\n"):
            line = line.strip()
            if not line.startswith("|"):
                continue
            cells = [c.strip() for c in line.strip("|").split("|")]
            if len(cells) < 3:
                continue
            card = cells[0].strip("`* ")
            state = cells[3] if len(cells) > 3 else ""
            if not state:
                continue
            partial = state.upper().startswith("PARTIAL") or " PARTIAL" in state.upper()[:40]
            m = OPEN_FIELD.search(state)
            u = OPEN_UNKNOWN.search(state)
            if partial:
                out[card] = (True, int(m.group(1)) if m else None, bool(u and u.group(1).strip()))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dispatch", default="docs/DISPATCH.tsv")
    ap.add_argument("--returns", nargs="*", default=["RETURNS-1NS.md", "RETURNS-IN2TINCT.md"])
    args = ap.parse_args()

    head, rows = read_tsv(args.dispatch)
    idx = {name: i for i, name in enumerate(head)}
    recs = returns_records(args.returns)

    returned = marked = 0
    missing, mismatched, no_source, no_source_named, unnamed, stray = [], [], [], [], [], []

    for r in rows:
        if len(r) != len(head):
            continue
        card = r[idx["card"]].strip()
        status = r[idx["status"]].strip()
        first = status.split(" ")[0].strip(";,") if status else ""
        if not first.startswith("returned"):
            if PARTIAL_TOKEN.search(status):
                stray.append((card, "a partial count on a row that does not say returned"))
            continue
        returned += 1
        token = PARTIAL_TOKEN.search(status)
        rec = recs.get(card)
        if rec is None:
            if token:
                stray.append((card, "a partial count with no PARTIAL record behind it"))
            continue
        partial, open_count, named = rec
        if not partial:
            if token:
                stray.append((card, "a partial count on a card whose record is not PARTIAL"))
            continue
        if open_count is None:
            if named:
                # 2026-12-30 (main): the escape is legitimate, and the escape carries its NAME on the row too.
                # A record that says `open=unknown reason=...` and a cell that says only `returned` leaves the
                # reader of the status column believing the card is answered, so that shape is a red now.
                if token and token.group(1) == 'unknown':
                    no_source_named.append((card, "the record names the absence of a count and the cell says so"))
                else:
                    unnamed.append((card, "the record names the absence of a count and the status cell does not "
                                          "carry partial(unknown)"))
            else:
                no_source.append((card, "the record says PARTIAL and carries neither open=<n> nor open=unknown reason=<text>"))
            continue
        if not token:
            missing.append((card, "PARTIAL open=%d and the status cell carries no partial(%d)"
                            % (open_count, open_count)))
            continue
        marked += 1
        if token.group(1) == 'unknown' or int(token.group(1)) != open_count:
            mismatched.append((card, "status partial(%s) against the record's open=%d"
                               % (token.group(1), open_count)))

    for card, why in missing:
        print("PARTIAL_NOT_MARKED %s (%s)" % (card, why))
    for card, why in mismatched:
        print("PARTIAL_COUNT_DISAGREES %s (%s)" % (card, why))
    for card, why in no_source:
        print("PARTIAL_COUNT_HAS_NO_SOURCE %s (%s)" % (card, why))
    for card, why in no_source_named:
        print("PARTIAL_COUNT_SOURCE_NAMED %s (%s)" % (card, why))
    for card, why in unnamed:
        print("PARTIAL_COUNT_NAMED_BUT_UNMARKED %s (%s)" % (card, why))
    for card, why in stray:
        print("PARTIAL_COUNT_WITHOUT_RETURN %s (%s)" % (card, why))

    print("PARTIAL_COUNT rows_returned=%d records_partial=%d marked=%d missing=%d mismatched=%d "
          "no_source=%d no_source_named=%d unnamed=%d stray=%d"
          % (returned, sum(1 for v in recs.values() if v[0]), marked, len(missing),
             len(mismatched), len(no_source), len(no_source_named), len(unnamed), len(stray)))
    _red = bool(missing or mismatched or no_source or unnamed or stray)
    print('PARTIAL_COUNT_RED missing=%d mismatched=%d no_source=%d unnamed=%d stray=%d'
          % (len(missing), len(mismatched), len(no_source), len(unnamed), len(stray)) if _red
          else 'PARTIAL_COUNT_OK missing=0 mismatched=0 no_source=0 unnamed=0 stray=0')
    return 1 if _red else 0


if __name__ == "__main__":
    sys.exit(main())
