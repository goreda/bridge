#!/usr/bin/env python3
"""check-land-authority.py - the landing table says who may write which tree, and a rule nothing reads is a sentence.

    check-land-authority.py [--file PATH]      (default: desk-records/land-authority.tsv)

The table is the answer to "which packet may be written, and by whom" (main, 2026-12-27 18:54). It carries two kinds of
row: `@policy` rows, which declare the (tree, integrator) pairs that may appear at all, and packet rows, which authorize
one packet. This gate reads both, so the policy is enforced instead of described:

    TREE_NOT_ALLOWED        the row names a tree that is not goreda/bridge or goreda/gor
    INTEGRATOR_NOT_DECLARED the row names an integrator that no @policy row declares for that tree
    LAB_PACKET_OFFERED      a lab packet (packets/1ns-*, packets/in2-*) is offered directly; the desk re-cuts it first
    NO_PATCH_NAMED          the row names no patch, so the runner would refuse it one step later anyway
    NO_PACKET_PATH          the row's first cell is not a packet path
    NO_POLICY               the table declares no @policy row, so nothing can be authorized

A table with zero packet rows is not a fault: it means nothing is authorized yet, and the offer step says so.

Per rule 23, one machine-readable line:

    verdict=<OK|RED> land_authority policy=<n> rows=<n> findings=<n> file=<path>
"""
import os
import sys

ALLOWED_TREES = ("goreda/bridge", "goreda/gor")
LAB_STATIONS = ("1ns", "in2")


def read_rows(path):
    try:
        text = open(path, encoding="utf-8").read()
    except OSError:
        return None
    policy, rows = [], []
    for line in text.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        cells = line.split("\t")
        cells += [""] * (6 - len(cells))
        if cells[0] == "@policy":
            policy.append((cells[4].strip(), cells[5].strip()))
        elif cells[0] == "packet":
            continue
        else:
            rows.append([c.strip() for c in cells[:6]])
    return policy, rows


def is_lab_packet(path):
    parts = path.split("/")
    if len(parts) < 3 or parts[0] != "packets":
        return False
    return parts[1] in LAB_STATIONS or parts[1].startswith(tuple(s + "-" for s in LAB_STATIONS))


def main(argv):
    path = os.path.join("desk-records", "land-authority.tsv")
    i = 1
    while i < len(argv):
        if argv[i] == "--file" and i + 1 < len(argv):
            path = argv[i + 1]
            i += 2
        else:
            print("LAND_AUTHORITY_UNMEASURED argument this gate does not understand: %r" % argv[i])
            return 2
    got = read_rows(path)
    if got is None:
        print("LAND_AUTHORITY_NO_TABLE file=%s does not exist, so no packet is authorized and nothing is offered" % path)
        print("verdict=GAP land_authority policy=0 rows=0 findings=0 file=%s" % path)
        return 2
    policy, rows = got
    findings = []
    if not policy:
        findings.append(("NO_POLICY", "-", "the table declares no @policy row, so no tree and no integrator can be allowed"))
    for tree, integrator in policy:
        if tree not in ALLOWED_TREES:
            findings.append(("TREE_NOT_ALLOWED", "@policy", "policy names tree %r, and only %s are offered"
                             % (tree, ", ".join(ALLOWED_TREES))))
        if not integrator:
            findings.append(("INTEGRATOR_NOT_DECLARED", "@policy", "policy row for %r names no integrator" % tree))
    for packet, _authority, patch, _message, tree, integrator in rows:
        if not packet.startswith("packets/"):
            findings.append(("NO_PACKET_PATH", packet or "-", "the first cell is not a packet path"))
            continue
        if is_lab_packet(packet):
            findings.append(("LAB_PACKET_OFFERED", packet, "a lab packet is offered directly; the desk re-cuts it as its own packet first"))
        if tree not in ALLOWED_TREES:
            findings.append(("TREE_NOT_ALLOWED", packet, "tree %r is not one of %s" % (tree, ", ".join(ALLOWED_TREES))))
        elif (tree, integrator) not in policy:
            findings.append(("INTEGRATOR_NOT_DECLARED", packet, "no @policy row declares integrator %r for tree %r"
                             % (integrator, tree)))
        if not patch:
            findings.append(("NO_PATCH_NAMED", packet, "the row names no patch, so the runner would refuse it one step later"))
    for code, subject, why in findings:
        print("LAND_AUTHORITY_REFUSED %-24s %-52s %s" % (code, subject, why))
    print("verdict=%s land_authority policy=%d rows=%d findings=%d file=%s"
          % ("OK" if not findings else "RED", len(policy), len(rows), len(findings), path))
    return 0 if not findings else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
