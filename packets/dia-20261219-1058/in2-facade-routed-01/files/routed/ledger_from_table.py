#!/usr/bin/env python3
"""Decide a ledger against the routed name table. A name in the table is covered; a name that is not
is unsupported, and the table is the citation. This is a claim about ROUTING, not about behaviour."""
import csv
import sys


def names(path):
    return {l.split("\t")[0] for l in open(path, encoding="utf-8").read().split("\n")
            if l.strip() and not l.startswith("#")}


def decide(table, ledger_in, ledger_out):
    routed = names(table)
    rows = list(csv.reader(open(ledger_in, encoding="utf-8"), delimiter="\t"))
    header, body = rows[0], rows[1:]
    out = [header]
    covered = unsupported = 0
    for r in body:
        name = r[1]
        if name in routed:
            out.append([r[0], name, r[2], "covered", "name is in routed-names.tsv"])
            covered += 1
        else:
            out.append([r[0], name, r[2], "unsupported", "name is not in routed-names.tsv"])
            unsupported += 1
    with open(ledger_out, "w", encoding="utf-8", newline="") as f:
        csv.writer(f, delimiter="\t", lineterminator="\n").writerows(out)
    return covered, unsupported


if __name__ == "__main__":
    c, u = decide(sys.argv[1], sys.argv[2], sys.argv[3])
    print("LEDGER_WRITTEN covered=%d unsupported=%d" % (c, u))
    rows = list(csv.reader(open(sys.argv[3], encoding="utf-8"), delimiter="\t"))[1:]
    bad = [r for r in rows if len(r) < 5 or r[3] not in ("covered", "unsupported") or not r[4].strip()]
    if bad:
        print("LEDGER_REFUSED %d row(s) without a decision or a reason" % len(bad))
        sys.exit(1)
    print("LEDGER_OK %d row(s), every one decided with a citation" % len(rows))
