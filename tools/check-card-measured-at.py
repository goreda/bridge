#!/usr/bin/env python3
"""A card that cites a line number says when it measured it.

Why: on 2026-12-28 a card reached a seat carrying line numbers read on 2026-12-20, and the file had moved: the defect it
described was real and already fixed at a line the card did not know about. The packet was not wrong when it was cut - it
was a measurement at a moment, and nothing on it said the moment had passed. A seat reading it the next day took it for
current. So a card that cites a line number carries `files/measured-at.txt`: one line, the moment its lines were read,
and a reader re-anchors before cutting rather than trusting a coordinate that has had time to move.

The moment is looked for on the first five non-empty lines, headings skipped, rather than at the first character,
because cards say it in more than one shape: one opens with the digits, one opens "Measured 2026-12-29T13:00+03:00", one
carries a `# measured-at` heading and the moment on the line under it. All three have said the same thing, and a gate
that refuses two of them refuses legitimate work. The zone is required, though, and a file whose moment is absent or
zone-less is still red: a stamp without a zone is a number a reader in another place cannot place.

A card cites a line number when its SPEC or README carries a `:123` shape, or when it ships a pins, anchors or scan table
whose columns name a line. Cards cut before 2026-12-28 are left alone and counted: the rule is born today, and a card
cannot answer a field that did not exist when it was written.

`--changed` is the push, not the working tree: prepush runs after the commit, so a scope read from `git diff HEAD` alone
is empty exactly when the gate is needed. The base is the one prepush resolved, and a base that does not resolve is
refused with no count rather than read as an empty scope.

Usage:
  python3 tools/check-card-measured-at.py            # every packet
  python3 tools/check-card-measured-at.py --changed   # only packets this diff touches
"""
import glob
import os
import pathlib
import re
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import gatebase  # noqa: E402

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
    """The packets this push carries: since the resolved base, in the working tree, and untracked.

    2026-12-29 (desk): this read `git diff --name-only HEAD` alone - the working tree against HEAD, which is empty on a
    clean tree, and prepush runs after the commit. A card cut, committed and pushed the ordinary way was therefore never
    in scope. Measured that night: packets/dia-20261229-2045/implement-1ns-218v2-sub-auto-modes reached 2c3769ec with a
    files/measured-at.txt carrying a digest and no moment at all, and the prepush line that exists to refuse exactly
    that printed CARD_MEASURED_AT_NOTHING over it. The scope is the push; a base that does not resolve is refused,
    because an unreadable scope is not an empty one.
    """
    dirs = set()
    for args in (["diff", "--name-only", gatebase.range_args(gatebase.resolve())],
                 ["diff", "--name-only", "HEAD"],
                 ["ls-files", "--others", "--exclude-standard"]):
        p = subprocess.run(["git"] + args, capture_output=True, text=True)
        if p.returncode != 0:
            raise gatebase.BaseUnresolved("git %s failed, so the packets this push carries were not read: %s"
                                          % (" ".join(args), p.stderr.strip()[:120]))
        for path in p.stdout.split("\n"):
            parts = path.strip().split("/")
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
        lines = [l.strip() for l in open(f, errors="replace").read().split("\n")]
        lines = [l for l in lines if l and not l.startswith("#")]
        first = lines[0] if lines else ""
        stamp_line = next((l for l in lines[:5] if STAMP.search(l)), None)
        if stamp_line is None:
            findings.append("CARD_BAD_MEASURED_AT %s files/measured-at.txt reads %r: none of its first five "
                            "non-empty lines (headings skipped) carries the moment as a date, a time and a zone "
                            "(Z, UTC or +HH[:MM]); a leading word is allowed, the zone is not optional"
                            % (d, first[:60]))
    return findings, judged, older


def main(argv):
    if "--changed" in argv:
        try:
            dirs = changed_packets()
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-card-measured-at.py", exc)
        scope = "this push"
    else:
        dirs = set(glob.glob("packets/*/*"))
        scope = "this tree"
    dirs = {d for d in dirs if os.path.isdir(d)}
    if not dirs:
        print("CARD_MEASURED_AT_NOTHING packets=0 judged=0 scope=%s - no packet in this scope, so this run measured "
              "no card; the same gate run without a scope judges the whole tree, which is why the scope is named here" % scope)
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
