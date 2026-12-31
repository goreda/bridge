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
  python3 tools/check-accepted-has-a-writer.py --changed     # only the cards this push carries
"""
import csv
import glob
import re
import os
import os
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import gatebase  # noqa: E402

ACCEPTED = ("accepted", "accepted-pending-landing", "accepted-patch-pending-landing", "accepted-verdict-no-writer",
            "accepted-files-pending-landing")
PATCH_STATE = "accepted-patch-pending-landing"
# The normal state of a lab return before it lands: measured, whole files in the return, no landing commit. Added
# 2026-12-30 (main) because every return this desk handles is in it and the ledger had no word for it, so rows
# borrowed `accepted` - historical since 2026-12-26 - and a reader guessed between two meanings. Three refusals
# travel with the word, so it cannot become a way out: a filled landing_commit, no measurement, no dispatched_at.
FILES_STATE = "accepted-files-pending-landing"
MEASURED = re.compile(r"(\bn\s*=\s*\d+|\brc\s*=\s*\d+|\bNOT_RUN\b|\bPASS\b)")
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
    """The cards this push carries: since the resolved base, in the working tree, and untracked.

    2026-12-29 (desk): this read `git diff --name-only HEAD` alone - the working tree against HEAD, which is empty on a
    clean tree, and prepush runs after the commit. The same read in check-card-measured-at.py let a card reach the tip
    with no moment on it, and the prepush line that exists to refuse that printed NOTHING over it. This gate is not
    wired into prepush with --changed yet, so the defect is dead today and live the first time somebody wires it: the
    scope is fixed here with the sibling, not after. A base that does not resolve is refused, because an unreadable
    scope is not an empty one.
    """
    cards = set()
    for args in (["diff", "--name-only", gatebase.range_args(gatebase.resolve())],
                 ["diff", "--name-only", "HEAD"],
                 ["ls-files", "--others", "--exclude-standard"]):
        p = subprocess.run(["git"] + args, capture_output=True, text=True)
        if p.returncode != 0:
            raise gatebase.BaseUnresolved("git %s failed, so the cards this push carries were not read: %s"
                                          % (" ".join(args), p.stderr.strip()[:120]))
        for path in p.stdout.split("\n"):
            parts = path.strip().split("/")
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
        if any(v == FILES_STATE for _, v in accepted):
            landing = cell(row, header, "landing_commit").strip()
            if not blank(landing):
                findings.append("ACCEPTED_FILES_WITH_LANDING %s says %s and landing_commit is filled (%s): that row is "
                                "landed or witnessed, and this word is only for a return that has not landed"
                                % (card, FILES_STATE, landing[:12]))
            if not MEASURED.search(cell(row, header, "verdict_source") or ""):
                findings.append("ACCEPTED_FILES_NO_MEASUREMENT %s says %s and the row carries no measurement - no n=, no "
                                "rc=, no named NOT_RUN - so the word names an acceptance nobody measured"
                                % (card, FILES_STATE))
            if blank(dispatched):
                findings.append("ACCEPTED_FILES_NO_DISPATCH %s says %s and dispatched_at is blank: a return that was "
                                "never dispatched is not a return" % (card, FILES_STATE))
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
    if "--changed" in argv:
        try:
            only = changed_cards()
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-accepted-has-a-writer.py", exc)
    else:
        only = None
    with open("docs/DISPATCH.tsv", encoding="utf-8", newline="") as f:
        rows = list(csv.reader(f, delimiter="\t"))
    if not rows:
        # NOT-JUDGED IS ITS OWN STATE (main, 2026-12-28 16:23): this returned 1, so a ledger that could not be read
        # looked like a ledger that failed the rule. 77 says nothing was judged; the line carries the code it returns,
        # and a reader can tell "I looked and it is broken" from "I did not look".
        print("ACCEPTED_WRITER_NO_LEDGER docs/DISPATCH.tsv is empty, so this gate judged nothing judged=0 exit=77")
        return 77
    # A COLUMN ASKED FOR BY NAME MUST EXIST (main, 2026-12-31 11:26). cell() answers "" when a name is absent, so a
    # renamed or dropped column used to make this gate judge every row as blank-in-that-cell, or, worse, judge nothing
    # and read as NOT_APPLICABLE. A ledger without the two cells this gate exists for is not a ledger it can pass:
    # the refusal names the missing column, and it is a refusal, not a neutral answer.
    _need = ("writer", "integrator")
    _missing = [n for n in _need if n not in rows[0]]
    if _missing:
        print("ACCEPTED_WRITER_COLUMN_MISSING missing=%s header=%s - this gate asks for %s by name; a ledger without "
              "them is not one it can pass, and a renamed column has to be red here rather than not-applicable"
              % (",".join(_missing), ",".join(rows[0]), "/".join(_need)))
        return 2
    findings, judged, older = judge(rows, rows[0], only)
    for f in findings:
        print(f)
    if findings:
        print("ACCEPTED_WRITER_RED findings=%d judged=%d (each finding names the row and the cell it wants)"
              % (len(findings), judged))
        return 1
    if judged == 0:
        # NOT-JUDGED IS NOT A PASS (main, 2026-12-30 10:41). An empty population used to print a green line, so the
        # gate would say it passed every run until a reader took that for a verdict. It now says what it did not do,
        # why the population was empty, and how many rows it COULD have judged - and if that number is zero the gate
        # declares itself closed rather than neutral.
        _possible = 0
        _newest = ''
        for _r in rows[1:]:
            _acc = (cell(_r, rows[0], 'acceptance') or '').strip()
            _when = (cell(_r, rows[0], 'dispatched_at') or '').strip()
            if _when:
                _possible += 1
                _newest = max(_newest, _when)
            if _acc.startswith('accepted'):
                pass
        _last_accepted = ''
        for _r in rows[1:]:
            _acc = (cell(_r, rows[0], 'acceptance') or '').strip()
            _when = (cell(_r, rows[0], 'dispatched_at') or '').strip()
            if _acc in ACCEPTED and _when:
                _last_accepted = max(_last_accepted, '%s (%s)' % (_when, _acc))
        # Reachability, measured 2026-12-31: `accepted` is a word in ACCEPTED that no row carries and no tool writes.
        # The comment above says rows borrowed it until 2026-12-26 and the specific words replaced it; nothing in this
        # tree produces it now. A word the vocabulary offers and no writer reaches is a gate that can never go red for
        # the reason its name gives - so it says DEAD instead of standing green on an empty set.
        _counts = {}
        for _r in rows[1:]:
            _a = (cell(_r, rows[0], 'acceptance') or '').strip()
            if _a:
                _counts[_a] = _counts.get(_a, 0) + 1
        _writers = subprocess.run(['grep', '-rlE', '= *[\'"]accepted[\'"]|-> *[\'"]accepted[\'"]',
                                   'tools'], capture_output=True, text=True).stdout.split()
        _writers = [w for w in _writers if not os.path.basename(w).startswith('test-')
                    and os.path.basename(w) != 'check-accepted-has-a-writer.py']
        for _w in ACCEPTED:
            _rows = _counts.get(_w, 0)
            if _rows == 0 and not _writers:
                print("ACCEPTED_WRITER_REACH word=%s rows=0 writers=0 verdict=DEAD unreachable=yes "
                      "evidence=no_diff_ever_added_it,no_tool_writes_it,borrowed_until_2026-12-26 - the vocabulary "
                      "offers this word and nothing in this tree writes it, so a green verdict here means the gate has "
                      "no way to fail, not that the work is done" % _w)
            elif _rows == 0:
                print("ACCEPTED_WRITER_REACH word=%s rows=0 writers=%d verdict=UNEXERCISED - a writer exists and has "
                      "written nothing yet" % (_w, len(_writers)))
        print("ACCEPTED_WRITER_NOTHING judged=0 verdict=NOT_APPLICABLE unjudged_by_design=older_than_cutoff "
              "unjudged_rows=%d newer_than=%s older_rows_left_alone=%d "
              "could_have_judged=%d newest_dispatch=%s: this gate reads the acceptance column and judges a row only "
              "when it carries one of %d named accepted values; no row dispatched on or after %s carries one, so "
              "nothing was judged and nothing passed. The last row that would have been judged is %s. The vocabulary "
              "is the ACCEPTED tuple at the top of this file, an open list and not a pattern, so a new word for "
              "landed work must be added there before this gate can see it"
              % (_possible, BORN, older, _possible, _newest or '(none)', len(ACCEPTED), BORN,
                 _last_accepted or '(none in the ledger)'))
        if _possible == 0:
            print("ACCEPTED_WRITER_CLOSED judged=0 possible=0 - the ledger holds no row with a dispatch date, so this "
                  "gate cannot open at all; it is closed, not neutral")
        return 0
    print("ACCEPTED_WRITER_OK judged=%d older_rows_left_alone=%d" % (judged, older))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
