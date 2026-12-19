#!/usr/bin/env python3
"""Three measurements over the inventory and the routed tables, each with its definition.

  MISMATCHES   typed rows where the inventory's kind and the routed site's operation disagree.
               A disagreement is a fact about two artifacts, not a defect in either: the inventory
               records the kind of the value the product handles, the routed table records what the
               call site does with the name.

  ANCHOR        of the rows the shipped table carries and the regeneration does not reproduce, how many
               point at a line that no longer holds that name while the SAME NAME IS STILL IN THE SAME
               FILE at another line ("anchor moved"), how many have the name in a different file, and
               how many have no such name anywhere. A row whose anchor moved is not a row whose route
               is gone.

  OFFBYONE      shift every typed citation one line and count how many still land on a routed site for
               the same name in the same file. That is the measure of "a wrong anchor does not mean the
               route is absent".

Standard library only. Codes and counts; the rows themselves go to files when asked.
"""
import argparse
import csv
import os
import sys

PREFIX = "archive/gor/"


def norm(path):
    return path[len(PREFIX):] if path.startswith(PREFIX) else path


def load_inventory(path):
    rows = []
    with open(path, encoding="utf-8") as f:
        for rec in csv.DictReader(f, delimiter="\t"):
            file_part, _, line_part = rec["call site file:line"].rpartition(":")
            rows.append((rec["kind"], rec["name"], norm(file_part), int(line_part), rec["value type"]))
    return rows


def load_sites(path):
    sites = {}
    with open(path, encoding="utf-8") as f:
        for ln in f:
            if not ln.strip() or ln.startswith("#"):
                continue
            cells = ln.rstrip("\n").split("\t")
            if cells[0] == "name":
                continue
            file_part, _, line_part = cells[3].rpartition(":")
            sites[(cells[0], norm(file_part), int(line_part))] = cells[2]
    return sites


def typed_rows(rows, sites):
    return [r for r in rows if (r[1], r[2], r[3]) in sites]


def mismatches(rows, sites):
    out = []
    for kind, name, path, line, value in typed_rows(rows, sites):
        operation = sites[(name, path, line)]
        if operation != kind:
            out.append((kind, operation, name, path, line, value))
    return out


def anchor_buckets(shipped, regen):
    name_file = {(n, f) for _k, n, f, _l, _v in regen}
    names = {n for _k, n, _f, _l, _v in regen}
    not_reproduced = sorted(set(shipped) - set(regen))
    moved, elsewhere, absent = [], [], []
    for kind, name, path, line, value in not_reproduced:
        row = (kind, name, path, line, value)
        if (name, path) in name_file:
            moved.append(row)
        elif name in names:
            elsewhere.append(row)
        else:
            absent.append(row)
    return not_reproduced, moved, elsewhere, absent


def offbyone(rows, sites):
    """Typed citations shifted by one line, split by whether the shifted line still holds a routed site
    for the same name in the same file."""
    hits, misses = [], []
    for kind, name, path, line, value in typed_rows(rows, sites):
        shifted = (name, path, line + 1)
        (hits if shifted in sites else misses).append((kind, name, path, line, value))
    return hits, misses


def self_check(here):
    base = os.path.join(here, "fixture")
    sites = load_sites(os.path.join(base, "sites.tsv"))
    shipped = load_inventory(os.path.join(base, "shipped.tsv"))
    regen = load_inventory(os.path.join(base, "regen.tsv"))
    got_mis = [(k, o, n) for k, o, n, _p, _l, _v in mismatches(regen, sites)]
    want_mis = [("property-set", "property-mutate", "a")]
    if got_mis != want_mis:
        print("SELFTEST_FAILED mismatches got=%r want=%r" % (got_mis, want_mis))
        return 1
    _nr, moved, elsewhere, absent = anchor_buckets(shipped, regen)
    got = (len(moved), len(elsewhere), len(absent))
    if got != (1, 1, 1):
        print("SELFTEST_FAILED anchor got=%r want=(1, 1, 1)" % (got,))
        return 1
    hits, misses = offbyone(regen, sites)
    if (len(hits), len(misses)) != (1, 1):
        print("SELFTEST_FAILED offbyone got=(%d, %d) want=(1, 1)" % (len(hits), len(misses)))
        return 1
    print("SELFTEST_OK mismatches=1 anchor=(1,1,1) offbyone=(1,1)")
    return 0


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--inventory")
    ap.add_argument("--sites")
    ap.add_argument("--shipped")
    ap.add_argument("--out-dir")
    ap.add_argument("--self-check", action="store_true")
    a = ap.parse_args(argv)
    here = os.path.dirname(os.path.abspath(__file__))

    if a.self_check:
        return self_check(here)

    sites = load_sites(a.sites)
    rows = load_inventory(a.inventory)
    mis = mismatches(rows, sites)
    print("MISMATCHES typed=%d disagree=%d" % (len(typed_rows(rows, sites)), len(mis)))
    shipped = load_inventory(a.shipped)
    not_reproduced, moved, elsewhere, absent = anchor_buckets(shipped, rows)
    print("ANCHOR not_reproduced=%d moved=%d elsewhere=%d absent=%d"
          % (len(not_reproduced), len(moved), len(elsewhere), len(absent)))
    hits, misses = offbyone(rows, sites)
    print("OFFBYONE still_routed=%d lost=%d" % (len(hits), len(misses)))
    if a.out_dir:
        os.makedirs(a.out_dir, exist_ok=True)
        with open(os.path.join(a.out_dir, "operation-mismatches.tsv"), "w", encoding="utf-8", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow(["inventory_kind", "routed_operation", "name", "file", "line", "value_type"])
            w.writerows(mis)
        with open(os.path.join(a.out_dir, "anchor-moved.tsv"), "w", encoding="utf-8", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow(["bucket", "kind", "name", "file", "line", "value_type"])
            for row in moved:
                w.writerow(["moved"] + list(row))
            for row in elsewhere:
                w.writerow(["elsewhere"] + list(row))
            for row in absent:
                w.writerow(["absent"] + list(row))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
