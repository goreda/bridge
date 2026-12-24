#!/usr/bin/env python3
"""poolstore - the public pool keeps identity and state; the coordinates live off the bridge.

Why this module exists: `docs/feed/pool.tsv` used to carry the product path, the line number, the
line's sha1, the base and post sha256 and a `product_ref` for every candidate. The bridge is public
and those are product coordinates, so the ledger that describes the work was the largest leak on it.
The row a reader may see now says what the work is (card, lab, state, title, date); the row the
miner needs says where it is, and that row lives beside the private assignments, not on the bridge.

Two stores, one row:

    pool.tsv                      public   card  lab  state  title  updated
    .private/pool-coordinates.tsv private  card  file line_no line_sha1 pattern base_sha256
                                           post_sha256 packet product_ref note consumers miner

`read_pool()` returns the two joined, so every caller that already reads `r["file"]` or
`r["line_sha1"]` keeps working unchanged; `write_pool(rows)` splits them again. A row with no private
half is still a row: it simply carries no coordinates, and a reader that needs one says so.

The private store's path is `$FEED_POOL_COORDS` when set, else `<repo>/.private/pool-coordinates.tsv`,
and `.private/` is git-ignored: a clone without the private half is a clone that cannot cut, not a
clone that publishes.
"""
import os

FEED = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(FEED))
POOL = os.path.join(FEED, "pool.tsv")

PUBLIC_COLS = ["card", "lab", "state", "title", "updated"]
# `mined.tsv` is the second ledger that is all coordinates: every product line ever judged, keyed by
# the line's own sha1. It has no public half worth keeping - a row without its file and line cannot
# stop a line being judged twice - so the whole file lives off the bridge.
MINED_COLS = ["file", "line_sha1", "line_no", "card", "state", "note"]
PRIVATE_COLS = ["card", "file", "line_no", "line_sha1", "pattern", "base_sha256",
                "post_sha256", "packet", "product_ref", "note", "consumers", "miner"]
# The joined shape the rest of the feed code reads. Kept in one place so a new column is added here
# and nowhere else.
ALL_COLS = ["card", "lab", "state", "file", "line_no", "line_sha1", "pattern",
            "base_sha256", "post_sha256", "packet", "product_ref", "updated", "note",
            "consumers", "miner", "title"]


def coords_path():
    return os.environ.get("FEED_POOL_COORDS") or os.path.join(ROOT, ".private", "pool-coordinates.tsv")


def mined_path():
    return os.environ.get("FEED_MINED_PATH") or os.path.join(ROOT, ".private", "mined.tsv")


PLACED_PUBLIC_COLS = ["card", "lab", "packet", "cut_ts"]
PLACED_PRIVATE_COLS = ["card", "packet", "post_sha256", "legacy_payload_sha", "superseded_manifest_sha"]
PLACED_ALL_COLS = PLACED_PUBLIC_COLS + PLACED_PRIVATE_COLS[2:]


def placed_path():
    return os.environ.get("FEED_PLACED_DIGESTS") or os.path.join(ROOT, ".private", "placed-digests.tsv")


def read_placed():
    """The placement record the feed reads: what was placed (public) joined with the bytes it placed."""
    rows = read_tsv(os.path.join(FEED, "placed.tsv"), PLACED_PUBLIC_COLS)
    private = {(r["card"], r["packet"]): r for r in read_tsv(placed_path(), PLACED_PRIVATE_COLS)}
    for r in rows:
        for k, v in private.get((r["card"], r["packet"]), {}).items():
            if k not in ("card", "packet") and v:
                r[k] = v
        for c in PLACED_ALL_COLS:
            r.setdefault(c, "")
    return rows


def write_placed(rows):
    write_tsv(os.path.join(FEED, "placed.tsv"), PLACED_PUBLIC_COLS, rows)
    write_tsv(placed_path(), PLACED_PRIVATE_COLS, rows)


APPLY_PUBLIC_COLS = ["card", "lab", "state", "module", "merge", "test_line", "area", "updated",
                     "stuck"]
APPLY_PRIVATE_COLS = ["card", "target", "base_sha256", "live_sha256", "post_sha256", "head",
                      "build", "note"]
APPLY_ALL_COLS = ["card", "lab", "state", "target", "module", "base_sha256", "live_sha256",
                  "post_sha256", "merge", "test_line", "area", "head", "build", "updated",
                  "stuck", "note"]


def apply_sha_path():
    return os.environ.get("FEED_APPLY_SHA") or os.path.join(ROOT, ".private", "apply-sha.tsv")


def read_apply():
    """The application line's rows: what each card is (public) joined with the file and bytes it is about."""
    rows = read_tsv(os.path.join(FEED, "apply.tsv"), APPLY_PUBLIC_COLS)
    private = {r["card"]: r for r in read_tsv(apply_sha_path(), APPLY_PRIVATE_COLS)}
    for r in rows:
        for k, v in private.get(r["card"], {}).items():
            if k != "card" and v:
                r[k] = v
        for c in APPLY_ALL_COLS:
            r.setdefault(c, "")
    return rows


def write_apply(rows):
    write_tsv(os.path.join(FEED, "apply.tsv"), APPLY_PUBLIC_COLS, rows)
    write_tsv(apply_sha_path(), APPLY_PRIVATE_COLS, rows)


ROUND_PUBLIC_COLS = ["round", "ts", "lab", "pool", "placed", "claimed", "returned", "applied", "stalls"]
ROUND_PRIVATE_COLS = ["round", "lab", "product_ref"]
ROUND_ALL_COLS = ROUND_PUBLIC_COLS + ["product_ref"]


def rounds_product_ref_path():
    return os.environ.get("FEED_ROUNDS_PRODUCT_REF") or os.path.join(ROOT, ".private", "rounds-product-ref.tsv")


def read_rounds():
    rows = read_tsv(os.path.join(FEED, "rounds.tsv"), ROUND_PUBLIC_COLS)
    private = {(r["round"], r["lab"]): r for r in read_tsv(rounds_product_ref_path(), ROUND_PRIVATE_COLS)}
    for r in rows:
        r["product_ref"] = private.get((r["round"], r["lab"]), {}).get("product_ref", "") or ""
    return rows


def write_rounds(rows):
    write_tsv(os.path.join(FEED, "rounds.tsv"), ROUND_PUBLIC_COLS, rows)
    write_tsv(rounds_product_ref_path(), ROUND_PRIVATE_COLS, rows)


DEBT_PUBLIC_COLS = ["target", "test", "first_seen", "state"]
DEBT_PRIVATE_COLS = ["target", "test", "ref"]
DEBT_ALL_COLS = ["target", "test", "ref", "first_seen", "state"]


def debt_ref_path():
    return os.environ.get("FEED_DEBT_REF") or os.path.join(ROOT, ".private", "area-debt-ref.tsv")


def read_debt():
    rows = read_tsv(os.path.join(FEED, "area-debt.tsv"), DEBT_PUBLIC_COLS)
    private = {(r["target"], r["test"]): r for r in read_tsv(debt_ref_path(), DEBT_PRIVATE_COLS)}
    for r in rows:
        r["ref"] = private.get((r["target"], r["test"]), {}).get("ref", "") or ""
    return rows


def write_debt(rows):
    write_tsv(os.path.join(FEED, "area-debt.tsv"), DEBT_PUBLIC_COLS, rows)
    write_tsv(debt_ref_path(), DEBT_PRIVATE_COLS, rows)


RETURNS_MISSING_COLS = ["card", "dir", "missing"]


def returns_missing_path():
    return os.environ.get("FEED_RETURNS_MISSING") or os.path.join(ROOT, ".private", "returns-missing.tsv")


def read_returns_missing():
    return read_tsv(returns_missing_path(), RETURNS_MISSING_COLS)


def write_returns_missing(rows):
    write_tsv(returns_missing_path(), RETURNS_MISSING_COLS, rows)


def read_mined():
    return read_tsv(mined_path(), MINED_COLS)


def write_mined(rows):
    write_tsv(mined_path(), MINED_COLS, rows)


def read_tsv(path, cols):
    rows = []
    if not os.path.isfile(path):
        return rows
    with open(path, encoding="utf-8") as fh:
        header = fh.readline().rstrip("\n").split("\t")
        for line in fh:
            line = line.rstrip("\n")
            if not line:
                continue
            cells = line.split("\t")
            row = {c: "" for c in cols}
            for i, c in enumerate(header):
                if c in row and i < len(cells):
                    row[c] = cells[i]
            rows.append(row)
    return rows


def write_tsv(path, cols, rows):
    d = os.path.dirname(path)
    if d:
        os.makedirs(d, exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\t".join(cols) + "\n")
        for r in rows:
            fh.write("\t".join((r.get(c) or "").replace("\t", " ").replace("\n", " ") for c in cols) + "\n")


def read_pool():
    """The pool a caller works with: public identity and state, joined with the private coordinates."""
    rows = read_tsv(POOL, PUBLIC_COLS)
    private = {r["card"]: r for r in read_tsv(coords_path(), PRIVATE_COLS)}
    for r in rows:
        for k, v in private.get(r["card"], {}).items():
            if k != "card" and v:
                r[k] = v
        for c in ALL_COLS:
            r.setdefault(c, "")
    return rows


def write_pool(rows):
    """Split the rows back: identity and state on the bridge, coordinates off it."""
    for r in rows:
        r["title"] = title_for(r)
    write_tsv(POOL, PUBLIC_COLS, rows)
    if os.environ.get("FEED_POOL_NO_PRIVATE") == "1":
        return
    write_tsv(coords_path(), PRIVATE_COLS, rows)


def title_for(row):
    """The public title: the failure class the candidate was mined for, never a location."""
    return (row.get("title") or row.get("pattern") or "").strip()
