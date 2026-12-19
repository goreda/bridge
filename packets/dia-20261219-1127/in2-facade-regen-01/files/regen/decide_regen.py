#!/usr/bin/env python3
"""Decide inventory rows against the routed tables, and compare two inventories row by row.

Three decisions per row, each a reason code, never prose:

    TYPED       the name is routed, and the row's file and line match a routed site for that name
    NAME_ONLY   the name is routed, but no routed site matches the row's file and line
    NOT_ROUTED  the name is not in the routed name table

A TYPED row is a routing claim at that call site, not a runtime support claim. A NAME_ONLY row is
undecided at site level and is reported as such rather than counted as covered.

The comparison mode answers the question the inventory provenance defect raises: when the same
(kind, name, file, line) key exists in both inventories, does its decision change?

Site paths in the shipped inventory carry an `archive/gor/` prefix that the routed tables do not, so
both sides are normalised before matching; the normalisation is one rule, printed by --explain.

Standard library only. Codes only in the assertions.
"""
import argparse
import csv
import os
import sys

PREFIX = "archive/gor/"


def norm(path):
    return path[len(PREFIX):] if path.startswith(PREFIX) else path


def split_site(site):
    path, _, line = site.rpartition(":")
    return norm(path), int(line)


def load_routed_sites(path):
    sites = set()
    with open(path, encoding="utf-8") as f:
        for ln in f:
            if not ln.strip() or ln.startswith("#"):
                continue
            cells = ln.rstrip("\n").split("\t")
            if cells[0] == "name":
                continue
            sites.add((cells[0], norm(cells[3].rpartition(":")[0]), int(cells[3].rpartition(":")[2])))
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
        return "NOT_ROUTED"
    return "TYPED" if (name, path, line) in sites else "NAME_ONLY"


def counts(decisions):
    out = {"TYPED": 0, "NAME_ONLY": 0, "NOT_ROUTED": 0}
    for d in decisions:
        out[d] += 1
    return out


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--inventory")
    ap.add_argument("--sites")
    ap.add_argument("--names")
    ap.add_argument("--out")
    ap.add_argument("--compare")
    ap.add_argument("--self-check", action="store_true")
    ap.add_argument("--explain", action="store_true")
    ap.add_argument("--changes", action="store_true")
    ap.add_argument("--out-dir", default=".")
    a = ap.parse_args(argv)

    if a.explain:
        print("NORMALISE strip the leading %r from a site path before matching" % PREFIX)
        print("TYPED name routed and the normalised file and line match a routed site")
        print("NAME_ONLY name routed, no routed site at that file and line")
        print("NOT_ROUTED name absent from the routed name table")
        return 0

    if a.changes:
        names = load_routed_names(a.names)
        sites = load_routed_sites(a.sites)
        left = {(r[0], r[1], r[2], r[3]): r for r in load_inventory(a.inventory)}
        right = {(r[0], r[1], r[2], r[3]): r for r in load_inventory(a.compare)}
        dl = {k: decide(v, names, sites) for k, v in left.items()}
        dr = {k: decide(v, names, sites) for k, v in right.items()}
        typed_left = {k for k, d in dl.items() if d == "TYPED"}
        typed_right = {k for k, d in dr.items() if d == "TYPED"}
        only_right = sorted(typed_right - typed_left)
        only_left = sorted(typed_left - typed_right)
        flips = [k for k in typed_right & set(left) if dl[k] != "TYPED"]
        with open(os.path.join(a.out_dir, "typed-regen-only.tsv"), "w", encoding="utf-8", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow(["kind", "name", "file", "line", "value_type", "key_in_shipped_inventory"])
            for k in only_right:
                w.writerow([k[0], k[1], k[2], k[3], right[k][4], "yes" if k in left else "no"])
        with open(os.path.join(a.out_dir, "typed-shipped-only.tsv"), "w", encoding="utf-8", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow(["kind", "name", "file", "line", "value_type", "key_in_regen_inventory"])
            for k in only_left:
                w.writerow([k[0], k[1], k[2], k[3], left[k][4], "yes" if k in right else "no"])
        both = len(typed_left & typed_right)
        print("TYPED_SETS shipped=%d regen=%d both=%d regen_only=%d shipped_only=%d same_key_flips=%d"
              % (len(typed_left), len(typed_right), both, len(only_right), len(only_left), len(flips)))
        print("REGEN_ONLY_SPLIT new_row=%d key_present_but_not_typed=%d"
              % (sum(1 for k in only_right if k not in left), len(flips)))
        print("SHIPPED_ONLY_SPLIT absent_from_regen=%d"
              % sum(1 for k in only_left if k not in right))
        return 0

    if a.self_check:
        base = "fixture/"
        names = load_routed_names(base + "routed-names.tsv")
        sites = load_routed_sites(base + "routed-sites.tsv")
        inv = load_inventory(base + "inventory.tsv")
        got = counts(decide(r, names, sites) for r in inv)
        want = {"TYPED": 1, "NAME_ONLY": 1, "NOT_ROUTED": 1}
        if got != want:
            print("SELFTEST_FAILED decide got=%s want=%s" % (got, want))
            return 1
        print("SELFTEST_OK decide %s" % got)
        got_c = compare(base + "inventory.tsv", base + "inventory-shifted.tsv", names, sites)
        want_c = {"rows_left": 3, "rows_right": 3, "typed_left": 1, "typed_right": 0, "groups": 3, "typed_groups_changed": 1}
        if got_c != want_c:
            print("SELFTEST_FAILED compare got=%s want=%s" % (got_c, want_c))
            return 1
        print("SELFTEST_OK compare %s" % got_c)
        return 0

    if a.compare:
        names = load_routed_names(a.names)
        sites = load_routed_sites(a.sites)
        got_c = compare(a.inventory, a.compare, names, sites)
        print("COMPARE rows_left=%d rows_right=%d typed_left=%d typed_right=%d groups=%d typed_groups_changed=%d"
              % (got_c["rows_left"], got_c["rows_right"], got_c["typed_left"], got_c["typed_right"],
                 got_c["groups"], got_c["typed_groups_changed"]))
        return 0

    names = load_routed_names(a.names)
    sites = load_routed_sites(a.sites)
    inv = load_inventory(a.inventory)
    decisions = [decide(r, names, sites) for r in inv]
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow(["kind", "name", "file", "line", "value_type", "decision"])
            for row, d in zip(inv, decisions):
                w.writerow([row[0], row[1], row[2], row[3], row[4], d])
    c = counts(decisions)
    print("DECIDED rows=%d typed=%d name_only=%d not_routed=%d" % (len(inv), c["TYPED"], c["NAME_ONLY"], c["NOT_ROUTED"]))
    return 0


def compare(left_path, right_path, names, sites):
    """Rows per inventory, typed rows per inventory, and how many (kind, name, file) groups change
    their typed-row count between the two sides. A line move that leaves a routed site shows up here."""
    left = load_inventory(left_path)
    right = load_inventory(right_path)
    def per_group(rows):
        g = {}
        for r in rows:
            key = (r[0], r[1], r[2])
            typed = g.setdefault(key, 0)
            if decide(r, names, sites) == "TYPED":
                g[key] = typed + 1
        return g
    gl, gr = per_group(left), per_group(right)
    groups = [k for k in gl if k in gr]
    changed = sum(1 for k in groups if gl[k] != gr[k])
    return {
        "rows_left": len(left),
        "rows_right": len(right),
        "typed_left": sum(1 for r in left if decide(r, names, sites) == "TYPED"),
        "typed_right": sum(1 for r in right if decide(r, names, sites) == "TYPED"),
        "groups": len(groups),
        "typed_groups_changed": changed,
    }


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
