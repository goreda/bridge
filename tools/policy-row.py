#!/usr/bin/env python3
"""Emit the architecture policy.tsv row a new-file card must carry (rule 53).

The gor architecture assessment fails on an unreviewed new file. A card that adds
one ships the row in the same packet, as files/POLICY-ROW.tsv, tab separated,
eight columns, no header:

    path  responsibility  planned target  allowed-small reason  baseline id  vendor class  bulk_file_count  bulk_tree_sha256

Usage:
    python3 tools/policy-row.py --path Packages/gorav/Sources/GorAVPlaybackCore/X.swift
    python3 tools/policy-row.py --path Sources/gor/Playback/Gorav.swift \
        --responsibility Gorav --target gor --baseline M6 --reason "single-feature file"

Defaults are the gorav-vendored shape measured in the archive policy.tsv
(`inputs/198k/reporter-*/files/archive/gor/architecture/policy.tsv`, 43
GorAVPlaybackCore rows): responsibility `gorav-vendored`, target `-`, empty
reason, baseline `gorav-vendor-2026-11-15`, empty vendor class, `-`/`-` bulk
columns.

Prints one line and one verdict:
    POLICY_ROW_OK columns=8 path=<path>
    POLICY_ROW_FAIL <reason>
"""
import argparse
import sys

COLUMNS = 8


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--path", required=True)
    ap.add_argument("--responsibility", default="gorav-vendored")
    ap.add_argument("--target", default="-")
    ap.add_argument("--reason", default="")
    ap.add_argument("--baseline", default="gorav-vendor-2026-11-15")
    ap.add_argument("--vendor-class", default="")
    ap.add_argument("--bulk-count", default="")
    ap.add_argument("--bulk-sha", default="")
    a = ap.parse_args()

    if not a.path or "\t" in a.path or " " in a.path:
        print(f"POLICY_ROW_FAIL path is not a clean repo path: {a.path!r}")
        return 1
    if "/" not in a.path:
        print(f"POLICY_ROW_FAIL path is not repo-relative: {a.path!r}")
        return 1
    row = [a.path, a.responsibility, a.target, a.reason, a.baseline,
           a.vendor_class, a.bulk_count, a.bulk_sha]
    if len(row) != COLUMNS:
        print(f"POLICY_ROW_FAIL columns={len(row)}")
        return 1
    print("\t".join(row))
    print(f"POLICY_ROW_OK columns={COLUMNS} path={a.path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
