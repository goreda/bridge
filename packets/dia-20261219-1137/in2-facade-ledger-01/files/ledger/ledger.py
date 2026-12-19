#!/usr/bin/env python3
"""Build a decision ledger over an inventory, with a citation on every row, and verify it.

Every row carries one of three decisions and a reason code, never prose:

    TYPED        the name is routed and the row's file and line match a routed site; the citation is
                 that site's file:line from the routed table
    NAME_ONLY    the name is routed but no routed site matches the row's file and line
    NOT_ROUTED   the name is absent from the routed name table

A TYPED row is a routing claim at that call site, not a runtime support claim. Verification refuses a
ledger whose TYPED citation is not in the routed table, whose decision is missing, or whose reason is
empty: LEDGER_REFUSED with the row count, exit 1.

Site paths in the shipped inventory carry an `archive/gor/` prefix the routed tables do not; both sides
are normalised before matching, and --explain prints that one rule.

Standard library only.
"""
import argparse
import csv
import os
import sys

PREFIX = "archive/gor/"


def norm(path):
    return path[len(PREFIX):] if path.startswith(PREFIX) else path


def load_routed_sites(path):
    sites = {}
    with open(path, encoding="utf-8") as f:
        for ln in f:
            if not ln.strip() or ln.startswith("#"):
                continue
            cells = ln.rstrip("\n").split("\t")
            if cells[0] == "name":
                continue
            site_path, _, site_line = cells[3].rpartition(":")
            sites[(cells[0], norm(site_path), int(site_line))] = (cells[2], cells[4])
    return sites


def load_routed_names(path):
    return {ln.split("\t")[0] for ln in open(path, encoding="utf-8").read().split("\n")
            if ln.strip() and not ln.startswith("#")}


def load_inventory(path):
    rows = []
    with open(path, encoding="utf-8") as f:
        for rec in csv.DictReader(f, delimiter="\t"):
            path_part, _, line_part = rec["call site file:line"].rpartition(":")
            rows.append((rec["kind"], rec["name"], norm(path_part), int(line_part), rec["value type"]))
    return rows


def decide(row, names, sites):
    kind, name, path, line, _value = row
    if name not in names:
        return "NOT_ROUTED", "NAME_NOT_ROUTED", ""
    if (name, path, line) in sites:
        return "TYPED", "ROUTED_SITE_MATCH", "%s:%d" % (path, line)
    return "NAME_ONLY", "NO_SITE_AT_THIS_LINE", ""


def build(inventory, names, sites):
    out = []
    for row in load_inventory(inventory):
        decision, reason, citation = decide(row, names, sites)
        out.append([row[0], row[1], row[2], row[3], row[4], decision, reason, citation])
    return out


def verify(rows, sites):
    bad = []
    for row in rows:
        kind, name, path, line, _value, decision, reason, citation = row
        if decision not in ("TYPED", "NAME_ONLY", "NOT_ROUTED") or not reason:
            bad.append(("DECISION_MISSING", name, path, line))
            continue
        if decision == "TYPED":
            key = (name, path, int(line))
            if key not in sites or citation != "%s:%d" % (path, int(line)):
                bad.append(("CITATION_NOT_IN_TABLE", name, path, line))
        elif citation:
            bad.append(("CITATION_ON_UNDECIDED_ROW", name, path, line))
    return bad


def counts(rows):
    out = {"TYPED": 0, "NAME_ONLY": 0, "NOT_ROUTED": 0}
    for row in rows:
        out[row[5]] += 1
    return out


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--inventory")
    ap.add_argument("--sites")
    ap.add_argument("--names")
    ap.add_argument("--out")
    ap.add_argument("--self-check", action="store_true")
    ap.add_argument("--explain", action="store_true")
    a = ap.parse_args(argv)

    if a.explain:
        print("NORMALISE strip the leading %r from a site path before matching" % PREFIX)
        print("TYPED a routed site exists at the row's file and line; the citation is that site")
        print("NAME_ONLY the name is routed but no routed site sits at that file and line")
        print("NOT_ROUTED the name is not in the routed name table")
        return 0

    if a.self_check:
        base = "fixture/"
        names, sites = load_routed_names(base + "routed-names.tsv"), load_routed_sites(base + "routed-sites.tsv")
        rows = build(base + "inventory.tsv", names, sites)
        got = counts(rows)
        want = {"TYPED": 1, "NAME_ONLY": 1, "NOT_ROUTED": 1}
        if got != want:
            print("SELFTEST_FAILED build got=%s want=%s" % (got, want))
            return 1
        print("SELFTEST_OK build %s" % got)
        if verify(rows, sites):
            print("SELFTEST_FAILED verify accepted a bad ledger")
            return 1
        broken = [list(r) for r in rows]
        broken[0][7] = "Sources/gor/Elsewhere.swift:1"
        if not verify(broken, sites):
            print("SELFTEST_FAILED verify accepted a citation that is not in the table")
            return 1
        print("SELFTEST_OK verify refuses a citation that is not in the table")
        return 0

    names, sites = load_routed_names(a.names), load_routed_sites(a.sites)
    rows = build(a.inventory, names, sites)
    bad = verify(rows, sites)
    if bad:
        print("LEDGER_REFUSED %d row(s) without a usable decision or citation" % len(bad))
        for item in bad[:5]:
            print("REFUSED %s %s %s:%s" % item)
        return 1
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow(["kind", "name", "file", "line", "value_type", "decision", "reason", "citation"])
            w.writerows(rows)
    c = counts(rows)
    print("LEDGER_WRITTEN typed=%d name_only=%d not_routed=%d" % (c["TYPED"], c["NAME_ONLY"], c["NOT_ROUTED"]))
    print("LEDGER_OK %d row(s), every one decided with a reason" % len(rows))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
