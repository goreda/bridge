"""The corpus: the real table's structure, and a ledger that must be refused when it is wrong.

Every case is built in memory from the real table, so the corpus cannot drift from the artifact it
tests. The runner asserts on codes, never on printed prose, and checks its own count.
"""
import csv
import os
import sys

import ledger_check

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE = os.path.join(HERE, "mpv-surface.tsv")
INVENTORY = os.path.join(HERE, "inventory.py")
TMP = os.path.join(HERE, ".tmp-ledger.tsv")

passed = 0
failed = 0


def record(name, ok, detail=""):
    global passed, failed
    if ok:
        passed += 1
        print("PASS %s" % name)
    else:
        failed += 1
        print("FAIL %s %s" % (name, detail))


def write_ledger(rows):
    with open(TMP, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerow(["kind", "name", "call site file:line", "decision", "reason"])
        w.writerows(rows)


def table_rows():
    rows = list(csv.reader(open(TABLE, encoding="utf-8"), delimiter="\t"))[1:]
    return [r for r in rows if len(r) >= 4]


def main():
    rows = table_rows()
    full = [[r[0], r[1], r[2], "covered", ""] for r in rows]

    # the table's own structure, against the generator that produced it
    codes = ledger_check.table_problems(TABLE, INVENTORY)
    record("the table matches the generator's header", "TABLE_HEADER" not in codes, str(codes))
    record("every row names one of the eight kinds", "TABLE_KIND" not in codes, str(codes))
    record("no (kind, name, call site) appears twice", "TABLE_DUPLICATE" not in codes, str(codes))
    record("every call site is <path>:<line>", "TABLE_SITE" not in codes, str(codes))
    record("the table carries rows", len(rows) > 1000, "%d rows" % len(rows))

    # the ledger, case by case
    write_ledger(full)
    record("a complete ledger over the real table is accepted",
           ledger_check.ledger_problems(TABLE, TMP) == [],
           str(ledger_check.ledger_problems(TABLE, TMP)))
    write_ledger(full[:-1])
    record("a ledger missing one row is refused", "LEDGER_INCOMPLETE" in ledger_check.ledger_problems(TABLE, TMP))
    write_ledger(full + [[rows[0][0], rows[0][1], rows[0][2], "covered", ""]])
    record("a row decided twice is refused", "LEDGER_DUPLICATE" in ledger_check.ledger_problems(TABLE, TMP))
    write_ledger(full + [["command", "not-in-the-table", "nowhere:1", "covered", ""]])
    record("a decision for a row the table does not carry is refused",
           "LEDGER_UNKNOWN_ROW" in ledger_check.ledger_problems(TABLE, TMP))
    bad = [list(r) for r in full]
    bad[0][3] = "deferred"
    write_ledger(bad)
    record("a decision that is neither covered nor unsupported is refused",
           "LEDGER_DECISION" in ledger_check.ledger_problems(TABLE, TMP))
    noreason = [list(r) for r in full]
    noreason[0][3] = "unsupported"
    write_ledger(noreason)
    record("unsupported with no reason is refused", "LEDGER_NO_REASON" in ledger_check.ledger_problems(TABLE, TMP))
    unsupported = [list(r) for r in full]
    unsupported[0][3] = "unsupported"
    unsupported[0][4] = "no GorAV facade surface for this command"
    write_ledger(unsupported)
    record("unsupported with a reason is accepted", ledger_check.ledger_problems(TABLE, TMP) == [])
    write_ledger([])
    record("an empty ledger is refused, not accepted as vacuously complete",
           "LEDGER_INCOMPLETE" in ledger_check.ledger_problems(TABLE, TMP))

    record("the runner measured every case", passed + failed == 13, "measured %d" % (passed + failed))
    if os.path.isfile(TMP):
        os.remove(TMP)
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
