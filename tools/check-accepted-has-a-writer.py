#!/usr/bin/env python3
"""An accepted return names the seat that writes the change and the seat that lands it.

Why: on 2026-12-28 the ledger carried eighteen rows reading `accepted-pending-landing`, and not one of their packets
held a patch file. The labs had returned verdicts, not code, and the status word said the work was waiting for a
landing that had never existed. A verdict with no writer is not inventory: it reads as a queue and it is a stack of
paper. So the vocabulary grows two words - `accepted-patch-pending-landing` for a row whose packet holds the patch,
`accepted-verdict-no-writer` for a row that is accepted and has nobody to write it - and this gate holds the two
facts a row must carry from now on: a `writer` and an `integrator`, both named, both seats.

`accepted-pending-landing` is HISTORICAL. Rows that carry it were written before the split; they read as
`accepted-verdict-no-writer` and this gate does not rewrite them, because a guessed writer is worse than a blank one.

The gate is dated, like the file_owner rule it sits beside: it judges rows dispatched on or after 2026-12-28, and it
says how many older rows it left alone rather than counting them as passes.

Usage:
  python3 tools/check-accepted-has-a-writer.py              # the whole ledger
  python3 tools/check-accepted-has-a-writer.py --changed     # only cards this diff touches
"""
import csv
import glob
import os
import subprocess
import sys

ACCEPTED = ("accepted", "accepted-pending-landing", "accepted-patch-pending-landing", "accepted-verdict-no-writer")
PATCH_STATE = "accepted-patch-pending-landing"
BORN = "2026-12-28"


def blank(v):
    return (v or "").strip() in ("", "-", "\u2014")


def cell(row, header, name):
    """A short row is a row written before the column was born: it answers nothing, it does not crash the reader."""
    try:
        i = header.index(name)
    except ValueError:
        return ""
    return row[i] if i < len(row) else ""


def changed_cards():
    out = subprocess.run(["git", "diff", "--name-only", "HEAD"], capture_output=True, text=True).stdout
    cards = set()
    for p in out.split("\n"):
        parts = p.split("/")
        if len(parts) >= 3 and parts[0] == "packets":
            cards.add(parts[2])
    return cards


def patches_for(card, packets_root):
    found = []
    for d in glob.glob(os.path.join(packets_root, "*", card)):
        found += glob.glob(os.path.join(d, "files", "*.patch")) + glob.glob(os.path.join(d, "files", "*.diff"))
        found += glob.glob(os.path.join(d, "*.patch")) + glob.glob(os.path.join(d, "*.diff"))
    return found


def judge(rows, header, only=None, packets_root="packets"):
    findings, judged, older = [], 0, 0
    for row in rows[1:]:
        card = cell(row, header, "card")
        if only is not None and card not in only:
            continue
        # Two columns carry this vocabulary, and a row is accepted if either of them says so: `status` is the older
        # cell and `acceptance` the one written today, and reading only one of them is how a row goes unjudged.
        cells = [(name, cell(row, header, name).strip()) for name in ("status", "acceptance")]
        accepted = [(name, v) for name, v in cells if v in ACCEPTED]
        if not accepted:
            continue
        status = accepted[0][1]
        dispatched = cell(row, header, "dispatched_at").strip()
        new = dispatched[:10] >= BORN
        if any(v == PATCH_STATE for _, v in accepted) and not patches_for(card, packets_root):
            findings.append("ACCEPTED_NO_PATCH %s says %s in %s and the packet holds no .patch or .diff, so the "
                            "word 'patch pending landing' names a patch nobody wrote"
                            % (card, PATCH_STATE, ",".join(n for n, v in accepted if v == PATCH_STATE)))
        if not new:
            older += 1
            continue
        judged += 1
        for name in ("writer", "integrator"):
            if blank(cell(row, header, name)):
                findings.append("ACCEPTED_NO_%s %s is accepted (%s) and the %s cell is blank: an accepted return "
                                "names the seat that writes the change and the seat that lands it, or it is not "
                                "accepted" % (name.upper(), card,
                                              ", ".join("%s=%s" % (n, v) for n, v in accepted), name))
    return findings, judged, older


def main(argv):
    only = changed_cards() if "--changed" in argv else None
    with open("docs/DISPATCH.tsv", encoding="utf-8", newline="") as f:
        rows = list(csv.reader(f, delimiter="\t"))
    if not rows:
        # NOT-JUDGED IS ITS OWN STATE (main, 2026-12-28 16:23): this returned 1, so a ledger that could not be read
        # looked like a ledger that failed the rule. 77 says nothing was judged; the line carries the code it returns,
        # and a reader can tell "I looked and it is broken" from "I did not look".
        print("ACCEPTED_WRITER_NO_LEDGER docs/DISPATCH.tsv is empty, so this gate judged nothing judged=0 exit=77")
        return 77
    findings, judged, older = judge(rows, rows[0], only)
    for f in findings:
        print(f)
    if findings:
        print("ACCEPTED_WRITER_RED findings=%d judged=%d (each finding names the row and the cell it wants)"
              % (len(findings), judged))
        return 1
    if judged == 0:
        print("ACCEPTED_WRITER_NOTHING judged=0 newer_than=%s older_rows_left_alone=%d: no row dispatched on or after "
              "%s carries an accepted status, so this run measured the ledger and found no new accepted row - it did "
              "not pass one" % (BORN, older, BORN))
        return 0
    print("ACCEPTED_WRITER_OK judged=%d older_rows_left_alone=%d" % (judged, older))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
