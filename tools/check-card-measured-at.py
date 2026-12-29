#!/usr/bin/env python3
"""A card that cites a line number says when it measured it.

Why: on 2026-12-28 a card reached a seat carrying line numbers read on 2026-12-20, and the file had moved: the defect it
described was real and already fixed at a line the card did not know about. The packet was not wrong when it was cut - it
was a measurement at a moment, and nothing on it said the moment had passed. A seat reading it the next day took it for
current. So a card that cites a line number carries `files/measured-at.txt`: one line, the moment its lines were read,
and a reader re-anchors before cutting rather than trusting a coordinate that has had time to move.

The moment is looked for on the first line rather than at its start, because a card that opens "Measured
2026-12-29T13:00+03:00" has said the same thing as one that opens with the digits - the fact is the moment, not the
first character. The zone is required, though: a stamp without one is a number a reader in another place cannot place.

A card cites a line number when its SPEC or README carries a `:123` shape, or when it ships a pins, anchors or scan table
whose columns name a line. Cards cut before 2026-12-28 are left alone and counted: the rule is born today, and a card
cannot answer a field that did not exist when it was written.

Usage:
  python3 tools/check-card-measured-at.py            # every packet
  python3 tools/check-card-measured-at.py --changed   # only packets this diff touches
"""
import glob
import os
import re
import subprocess
import sys

BORN = "20261228"
LINE_CITE = re.compile(r"(?<![0-9]):\d{1,5}(?![0-9])")
STAMP = re.compile(r"\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}(?::\d{2})?(?:\s?(?:Z|UTC|[+-]\d{2}(?::?\d{2})?))")
TABLES = ("pins.tsv", "anchors.tsv", "scan.tsv")


def cut_stamp(card_dir):
    """The packet's own name carries the cut: packets/dia-YYYYMMDD-HHMM/<card>."""
    m = re.search(r"dia-(\d{8})-\d{4}", card_dir)
    return m.group(1) if m else None


def cites_a_line(card_dir):
    for name in ("SPEC.md", "README.md"):
        p = os.path.join(card_dir, name)
        if os.path.exists(p):
            if LINE_CITE.search(open(p, errors="replace").read()):
                return "a :line in %s" % name
    for t in TABLES:
        p = os.path.join(card_dir, "files", t)
        if os.path.exists(p):
            head = open(p, errors="replace").readline().lower()
            if "line" in head:
                return "files/%s has a line column" % t
    return None


def changed_packets():
    out = subprocess.run(["git", "diff", "--name-only", "HEAD"], capture_output=True, text=True).stdout
    dirs = set()
    for p in out.split("\n"):
        parts = p.split("/")
        if len(parts) >= 3 and parts[0] == "packets":
            dirs.add(os.path.join(parts[0], parts[1], parts[2]))
    return dirs


def judge(card_dirs):
    findings, judged, older = [], 0, 0
    for d in sorted(card_dirs):
        cut = cut_stamp(d)
        if cut is None or cut < BORN:
            older += 1
            continue
        why = cites_a_line(d)
        if why is None:
            continue
        judged += 1
        f = os.path.join(d, "files", "measured-at.txt")
        if not os.path.exists(f):
            findings.append("CARD_NO_MEASURED_AT %s cites %s and carries no files/measured-at.txt: a line number "
                            "without the moment it was read is a coordinate a reader will take for current" % (d, why))
            continue
        first = open(f, errors="replace").read().strip().split("\n")[0].strip()
        if not STAMP.search(first):
            findings.append("CARD_BAD_MEASURED_AT %s files/measured-at.txt reads %r: its first line must carry the "
                            "moment as a date, a time and a zone (Z, UTC or +HH[:MM]). A leading word is allowed; the "
                            "zone is not optional" % (d, first[:60]))
    return findings, judged, older


def main(argv):
    dirs = changed_packets() if "--changed" in argv else set(glob.glob("packets/*/*"))
    dirs = {d for d in dirs if os.path.isdir(d)}
    if not dirs:
        print("CARD_MEASURED_AT_NOTHING no packet in scope, so this run measured no card")
        return 0
    findings, judged, older = judge(dirs)
    for f in findings:
        print(f)
    if findings:
        print("CARD_MEASURED_AT_RED findings=%d judged=%d" % (len(findings), judged))
        return 1
    if judged == 0:
        print("CARD_MEASURED_AT_NOTHING packets=%d judged=0 older_packets_left_alone=%d: no card cut on or after %s "
              "cites a line number, so this run did not pass one" % (len(dirs), older, BORN))
        return 0
    print("CARD_MEASURED_AT_OK judged=%d older_packets_left_alone=%d" % (judged, older))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
