#!/usr/bin/env python3
"""Split one public feed ledger into its public half and its private store, and prove nothing was lost.

The failure this exists for: while `docs/feed/apply.tsv` was being split, the private store was rewritten
from the *new* public half, so the three landing shas and five notes that only lived in the old public
columns came out empty. Nothing printed a warning - the public file looked right. The desk caught it by
looking. This tool is the mechanism instead of the looking: for every column of the ledger it counts the
non-empty values in the file as it was, counts them again in the joined state after the split, and fails
when any column lost a value.

    tools/migrate-feed-ledger.py --ledger apply --from /tmp/apply-before.tsv            # verify only
    tools/migrate-feed-ledger.py --ledger apply --from /tmp/apply-before.tsv --apply    # split, then verify

The ledgers and their stores are defined once, in docs/feed/poolstore.py.
"""
import argparse
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "docs", "feed"))
import poolstore  # noqa: E402

LEDGERS = {
    "pool": (poolstore.ALL_COLS, poolstore.read_pool, poolstore.write_pool),
    "mined": (poolstore.MINED_COLS, poolstore.read_mined, poolstore.write_mined),
    "placed": (poolstore.PLACED_ALL_COLS, poolstore.read_placed, poolstore.write_placed),
    "apply": (poolstore.APPLY_ALL_COLS, poolstore.read_apply, poolstore.write_apply),
    "rounds": (poolstore.ROUND_ALL_COLS, poolstore.read_rounds, poolstore.write_rounds),
    "debt": (poolstore.DEBT_ALL_COLS, poolstore.read_debt, poolstore.write_debt),
}


def counts(rows, cols):
    return {c: sum(1 for r in rows if (r.get(c) or "").strip()) for c in cols}


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--ledger", required=True, choices=sorted(LEDGERS))
    ap.add_argument("--from", dest="src", required=True, help="the ledger file as it was before the split")
    ap.add_argument("--apply", action="store_true", help="write the split before verifying")
    args = ap.parse_args(argv)

    cols, reader, writer = LEDGERS[args.ledger]
    before = poolstore.read_tsv(args.src, cols)
    if not before:
        print(f"MIGRATE_RED {args.ledger}: {args.src} holds no rows")
        return 1
    if args.apply:
        writer(before)
    after = reader()
    if len(after) != len(before):
        print(f"MIGRATE_RED {args.ledger}: {len(before)} row(s) before, {len(after)} after")
        return 1
    b, a = counts(before, cols), counts(after, cols)
    bad = []
    gained = []
    for c in cols:
        note = ""
        if a[c] > b[c]:
            note = "  (derived on write; nothing lost)"
            gained.append(c)
        print(f"MIGRATE_COL {args.ledger} {c} {b[c]} -> {a[c]}{note}")
        # A column may appear (a derived one, like the pool's title); it may never lose a value.
        if a[c] < b[c]:
            bad.append(f"{c}: {b[c]} non-empty before, {a[c]} after")
    print(f"MIGRATE {args.ledger} rows={len(before)} columns={len(cols)} lost={len(bad)} derived={len(gained)}")
    for msg in bad:
        print("MIGRATE_PROBLEM " + msg)
    if bad:
        print("MIGRATE_RED")
        return 1
    print("MIGRATE_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
