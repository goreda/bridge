"""Check a facade decision ledger against the mpv surface table.

The table is the source-derived inventory of every mpv command and property the shipped gor
source reaches. The ledger is the migration decision: for each row, either the GorAV facade covers
it, or it is deliberately unsupported with a reason. This module answers one question - is the
ledger complete, unique and honest about the table in front of it - and returns reason codes, never
prose, so a caller asserts on codes.

Nothing here reads Swift and nothing here needs a Swift toolchain: the table and the ledger are
data, and the check is over data.
"""
import csv
import os
import re
import sys

CODES = {
    "TABLE_HEADER",          # the table's header is not the generator's header
    "TABLE_EMPTY",           # no rows
    "TABLE_KIND",            # a kind outside the eight the generator emits
    "TABLE_DUPLICATE",       # the same (kind, name, call site) twice
    "TABLE_SITE",            # a call site that is not <path>:<line>
    "TABLE_DYNAMIC_EXPR",    # a -dynamic row that lost its source expression
    "LEDGER_INCOMPLETE",     # a table row with no decision
    "LEDGER_UNKNOWN_ROW",    # a decision for a row the table does not carry
    "LEDGER_DUPLICATE",      # two decisions for one row
    "LEDGER_DECISION",       # a decision that is neither covered nor unsupported
    "LEDGER_NO_REASON",      # unsupported with no reason
}

KINDS = {
    "command", "command-dynamic",
    "property-get", "property-get-dynamic",
    "property-set", "property-set-dynamic",
    "property-mutate", "property-observe", "property-observe-dynamic",
}
HEADER = ["kind", "name", "call site file:line", "value type"]
DECISIONS = {"covered", "unsupported"}


def generator_header(inventory_path):
    """The header the generator writes, read from the generator's own bytes."""
    m = re.search(r"w\.writerow\((\[[^\]]*\])\)", open(inventory_path, encoding="utf-8").read())
    return [c.strip().strip("'\"") for c in m.group(1).strip("[]").split(",")] if m else []


def load_table(path):
    rows = list(csv.reader(open(path, encoding="utf-8"), delimiter="\t"))
    return rows[0] if rows else [], rows[1:]


def table_problems(table_path, inventory_path):
    codes = []
    header, rows = load_table(table_path)
    if header != generator_header(inventory_path):
        codes.append("TABLE_HEADER")
    if not rows:
        codes.append("TABLE_EMPTY")
        return codes
    seen = set()
    for cells in rows:
        if len(cells) < 4:
            codes.append("TABLE_KIND")
            continue
        kind, name, site, typ = cells[0], cells[1], cells[2], cells[3]
        if kind not in KINDS:
            codes.append("TABLE_KIND")
        if not re.match(r"^\S+:\d+$", site):
            codes.append("TABLE_SITE")
        if kind.endswith("-dynamic") and not typ.strip():
            codes.append("TABLE_DYNAMIC_EXPR")
        key = (kind, name, site)
        if key in seen:
            codes.append("TABLE_DUPLICATE")
        seen.add(key)
    return sorted(set(codes))


def ledger_problems(table_path, ledger_path):
    header, rows = load_table(table_path)
    keys = {(r[0], r[1], r[2]) for r in rows if len(r) >= 3}
    codes = []
    seen = {}
    for cells in list(csv.reader(open(ledger_path, encoding="utf-8"), delimiter="\t"))[1:]:
        if len(cells) < 4:
            codes.append("LEDGER_DECISION")
            continue
        key = (cells[0], cells[1], cells[2])
        decision, reason = cells[3].strip(), cells[4].strip() if len(cells) > 4 else ""
        if key not in keys:
            codes.append("LEDGER_UNKNOWN_ROW")
            continue
        if key in seen:
            codes.append("LEDGER_DUPLICATE")
        seen[key] = decision
        if decision not in DECISIONS:
            codes.append("LEDGER_DECISION")
        elif decision == "unsupported" and not reason:
            codes.append("LEDGER_NO_REASON")
    if keys - set(seen):
        codes.append("LEDGER_INCOMPLETE")
    return sorted(set(codes))


def main(argv):
    if len(argv) != 4:
        print("usage: python3 ledger_check.py <table.tsv> <ledger.tsv> <inventory.py>")
        return 2
    codes = table_problems(argv[1], argv[3]) + ledger_problems(argv[1], argv[2])
    for c in codes:
        print("LEDGER_REFUSED " + c)
    print("LEDGER_OK" if not codes else "LEDGER_REFUSED %d reason(s)" % len(codes))
    return 0 if not codes else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
