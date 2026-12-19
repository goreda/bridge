#!/usr/bin/env python3
"""Line-shift histogram between the shipped mpv surface inventory and its regeneration.

Every number this script prints carries its basis in the same line, because a
histogram without its counting basis is the defect this delivery is about.

Two bases are computed, both over (kind, name, file) groups that exist in both tables:

  basis A  "all groups"            every such group, whatever its row count.
                                   Rows inside a group are sorted by line on each side and
                                   paired by rank (1st with 1st, 2nd with 2nd, ...).
                                   A pair contributes shift = regen line - shipped line.
                                   Groups whose two sides have different row counts leave
                                   the surplus rows unpaired; they are counted and reported,
                                   never dropped silently.

  basis B  "single-line groups"    only groups with exactly one row on each side, where the
                                   shift is the whole group's shift and needs no pairing rule.
                                   One shift per group.

Run inside a checkout of the bridge repository, with no arguments:

    python3 deliveries/gor-inventory-provenance-20261219-r2/histogram.py

or pass the two tables explicitly:

    python3 histogram.py --shipped <mpv-surface.tsv> --regen <inventory-....tsv>
"""
import argparse
import collections
import csv
import sys

SHIPPED = "snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69/archive/gor/Tests/PlayerBackend/mpv-surface.tsv"
REGEN = "deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv"


def load(path):
    rows = []
    with open(path, newline="") as handle:
        for record in csv.DictReader(handle, delimiter="\t"):
            site = record["call site file:line"]
            path_part, _, line_part = site.rpartition(":")
            rows.append((record["kind"], record["name"], path_part, int(line_part), record["value type"]))
    return rows


def group_by_site(rows):
    groups = collections.defaultdict(list)
    for kind, name, path, line, _value_type in rows:
        groups[(kind, name, path)].append(line)
    return groups


def basis_a(shipped, regen):
    gs, gr = group_by_site(shipped), group_by_site(regen)
    both = [key for key in gs if key in gr]
    hist = collections.Counter()
    unpaired_shipped = unpaired_regen = paired = 0
    for key in both:
        left, right = sorted(gs[key]), sorted(gr[key])
        for index, (a, b) in enumerate(zip(left, right)):
            hist[b - a] += 1
            paired += 1
        if len(left) > len(right):
            unpaired_shipped += len(left) - len(right)
        elif len(right) > len(left):
            unpaired_regen += len(right) - len(left)
    return {
        "groups": len(both),
        "paired": paired,
        "unpaired_shipped": unpaired_shipped,
        "unpaired_regen": unpaired_regen,
        "hist": hist,
    }


def basis_b(shipped, regen):
    gs, gr = group_by_site(shipped), group_by_site(regen)
    hist = collections.Counter()
    groups = 0
    for key in gs:
        if key in gr and len(gs[key]) == 1 and len(gr[key]) == 1:
            hist[gr[key][0] - gs[key][0]] += 1
            groups += 1
    return {"groups": groups, "hist": hist}


def render(label, definition, result):
    total = sum(result["hist"].values())
    print("%s - %s" % (label, definition))
    print("  groups: %d   shifts counted: %d" % (result["groups"], total))
    if result.get("unpaired_shipped") or result.get("unpaired_regen"):
        print(
            "  unpaired rows: %d on the shipped side, %d on the regeneration side"
            % (result["unpaired_shipped"], result["unpaired_regen"])
        )
    for shift, count in sorted(result["hist"].items(), key=lambda item: (-item[1], item[0])):
        sign = "%+d" % shift
        print("  %-5s %4d" % (sign, count))
    print("")


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--shipped", default=SHIPPED)
    parser.add_argument("--regen", default=REGEN)
    args = parser.parse_args(argv)

    shipped, regen = load(args.shipped), load(args.regen)
    print("shipped: %s  (%d rows)" % (args.shipped, len(shipped)))
    print("regen:   %s  (%d rows)" % (args.regen, len(regen)))
    print("")
    render(
        "basis A, all groups",
        "every (kind, name, file) group present in both tables; rows paired by rank within the group",
        basis_a(shipped, regen),
    )
    render(
        "basis B, single-line groups",
        "only (kind, name, file) groups with exactly one row on each side; one shift per group",
        basis_b(shipped, regen),
    )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
