#!/usr/bin/env python3
"""Count the bridge ledger from the served tree, independently of whatever produced it.

What it counts, and the definition of each number, because a count without its definition is the
defect this card exists for:

    PACKETS            directories at packets/<dia>/<packet>/ - two levels, no deeper
    FILES              every file under those directories
    WITH_MANIFEST      packets that carry MANIFEST.tsv at their root
    MANIFEST_ROWS      data rows across those manifests, header excluded
    PLACED_ROWS        data rows in docs/feed/placed.tsv, header excluded
    UNROWED            packets with no placed row naming that path
    ROWED_MISSING      placed rows naming a path that is not a packet directory
    SHA_MISMATCH       placed rows whose post_sha256 is not sha256(MANIFEST.tsv) of the packet it
                       names. This is the convention this audit assumes: post_sha256 is the sha256 of
                       the packet's MANIFEST.tsv bytes. A row written under a different convention
                       will show here, and that is a finding about the convention, not proof of a lie
    DELIVERIES         directories at deliveries/
    RETURNS            directories at returns/

Two counts are pinned to a declared baseline rather than treated as errors, because most packets
legitimately have no placed row and most old packets legitimately carry no manifest:

    UNROWED_BASELINE          770
    MANIFEST_ABSENT_BASELINE  745

A count at or below its baseline is normal and the run stays green. A count above it exits 1: the
baseline may only be raised on purpose, by editing this file, and that edit is the record of the
decision. A packet that has a placed row but no manifest is always an error, whatever the baseline.

Exit 1 when unrowed rises above its baseline, manifest_absent rises above its baseline, any row names a
missing packet, any rowed packet has no manifest, any row is undecided or has an empty reason, or any
sha disagrees under the stated convention.
"""
import argparse
import hashlib
import os
import sys


def packets_of(root):
    base = os.path.join(root, "packets")
    out = []
    if not os.path.isdir(base):
        return out
    for dia in sorted(os.listdir(base)):
        dia_dir = os.path.join(base, dia)
        if not os.path.isdir(dia_dir):
            continue
        for packet in sorted(os.listdir(dia_dir)):
            packet_dir = os.path.join(dia_dir, packet)
            if os.path.isdir(packet_dir):
                out.append("packets/%s/%s" % (dia, packet))
    return out


def placed_rows(root):
    path = os.path.join(root, "docs", "feed", "placed.tsv")
    if not os.path.isfile(path):
        return []
    lines = [ln for ln in open(path, encoding="utf-8").read().splitlines() if ln.strip()]
    return [ln.split("\t") for ln in lines[1:]]


UNROWED_BASELINE = 770
MANIFEST_ABSENT_BASELINE = 745


def audit(root):
    packets = packets_of(root)
    files = 0
    with_manifest = 0
    manifest_rows = 0
    for packet in packets:
        for _dirpath, _dirnames, filenames in os.walk(os.path.join(root, packet)):
            files += len(filenames)
        manifest = os.path.join(root, packet, "MANIFEST.tsv")
        if os.path.isfile(manifest):
            with_manifest += 1
            manifest_rows += sum(1 for ln in open(manifest, encoding="utf-8").read().splitlines()[1:] if ln.strip())
    manifest_absent = [p for p in packets if not os.path.isfile(os.path.join(root, p, "MANIFEST.tsv"))]
    rows = placed_rows(root)
    named = {r[2] for r in rows if len(r) > 2 and r[2]}
    unrowed = [p for p in packets if p not in named]
    rowed_missing = sorted(p for p in named if not os.path.isdir(os.path.join(root, p)))
    sha_mismatch = []
    undecided = []
    for row in rows:
        if len(row) < 5 or not row[4].strip():
            undecided.append(row[0] if row else "")
            continue
        manifest = os.path.join(root, row[2], "MANIFEST.tsv")
        if not os.path.isfile(manifest):
            continue
        digest = hashlib.sha256(open(manifest, "rb").read()).hexdigest()
        if digest != row[4]:
            sha_mismatch.append(row[0])
    deliveries = sum(1 for x in os.listdir(os.path.join(root, "deliveries"))
                     if os.path.isdir(os.path.join(root, "deliveries", x))) if os.path.isdir(os.path.join(root, "deliveries")) else 0
    returns = sum(1 for x in os.listdir(os.path.join(root, "returns"))
                  if os.path.isdir(os.path.join(root, "returns", x))) if os.path.isdir(os.path.join(root, "returns")) else 0
    return {
        "packets": len(packets),
        "files": files,
        "with_manifest": with_manifest,
        "manifest_absent": [p for p in packets if not os.path.isfile(os.path.join(root, p, "MANIFEST.tsv"))],
        "manifest_rows": manifest_rows,
        "placed_rows": len(rows),
        "unrowed": unrowed,
        "manifest_absent": manifest_absent,
        "rowed_missing": rowed_missing,
        "sha_mismatch": sha_mismatch,
        "undecided": undecided,
        "deliveries": deliveries,
        "returns": returns,
    }


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--self-check", action="store_true")
    ap.add_argument("--list", action="store_true", help="name every row behind a non-zero count")
    a = ap.parse_args(argv)

    if a.self_check:
        root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixture", "tree")
        got = audit(root)
        want = {"packets": 3, "files": 5, "with_manifest": 2, "manifest_rows": 2, "placed_rows": 3,
                "unrowed": ["packets/dia-1/pk-c"], "rowed_missing": ["packets/dia-1/pk-gone"],
                "sha_mismatch": ["pk-b"], "undecided": [], "deliveries": 1, "returns": 1,
                "manifest_absent": ["packets/dia-1/pk-c"]}
        if got != want:
            print("SELFTEST_FAILED audit")
            for key in sorted(want):
                if got.get(key) != want[key]:
                    print("  %s got=%r want=%r" % (key, got.get(key), want[key]))
            return 1
        stray = []
        for walk_root, _dirs, filenames in os.walk(root):
            for name in filenames:
                if name.endswith(".pyc") or "__pycache__" in walk_root:
                    stray.append(os.path.join(walk_root, name))
        if stray:
            print("SELFTEST_FAILED fixture carries bytecode or cache files: %s" % stray[:3])
            return 1
        print("SELFTEST_OK audit %s" % {k: got[k] for k in ("packets", "files", "with_manifest", "manifest_rows", "placed_rows", "deliveries", "returns")})
        print("SELFTEST_OK fixture carries no bytecode or cache file")
        return 0

    got = audit(a.root)
    print("LEDGER packets=%d files=%d with_manifest=%d manifest_rows=%d placed_rows=%d deliveries=%d returns=%d"
          % (got["packets"], got["files"], got["with_manifest"], got["manifest_rows"], got["placed_rows"],
             got["deliveries"], got["returns"]))
    print("DISCREPANCY unrowed=%d (baseline %d) manifest_absent=%d (baseline %d) rowed_missing=%d sha_mismatch=%d undecided=%d"
          % (len(got["unrowed"]), UNROWED_BASELINE, len(got["manifest_absent"]), MANIFEST_ABSENT_BASELINE,
             len(got["rowed_missing"]), len(got["sha_mismatch"]), len(got["undecided"])))
    if a.list:
        for label in ("unrowed", "manifest_absent", "rowed_missing", "sha_mismatch", "undecided"):
            for item in got[label]:
                print("  %s %s" % (label.upper(), item))
    rowed_without_manifest = [p for p in got["manifest_absent"] if p in {r[2] for r in placed_rows(a.root)}]
    over_unrowed = max(0, len(got["unrowed"]) - UNROWED_BASELINE)
    over_absent = max(0, len(got["manifest_absent"]) - MANIFEST_ABSENT_BASELINE)
    bad = (len(got["rowed_missing"]) + len(got["sha_mismatch"]) + len(got["undecided"])
           + len(rowed_without_manifest) + over_unrowed + over_absent)
    if rowed_without_manifest:
        print("MANIFEST_ABSENT_ON_ROWED %d packet(s) have a placed row and no manifest" % len(rowed_without_manifest))
    if over_unrowed:
        print("UNROWED_OVER_BASELINE +%d above %d" % (over_unrowed, UNROWED_BASELINE))
    if over_absent:
        print("MANIFEST_ABSENT_OVER_BASELINE +%d above %d" % (over_absent, MANIFEST_ABSENT_BASELINE))
    if bad:
        print("LEDGER_REFUSED %d row(s) or packet(s) disagree with the ledger" % bad)
        return 1
    print("LEDGER_OK every placed row names a packet and matches its manifest")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
