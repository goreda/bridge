#!/usr/bin/env python3
"""The status cell is a closed vocabulary; anything else is a finding.

Why: a cell that holds free text cannot be filtered. Twice on 2026-12-25 a published status cell carried
something that should not have been published (a private return note, a seat's internal detail, an application
quote, a shortened digest, a peer timestamp). Cleaning the eight rows does not stop the ninth; a closed
vocabulary with a gate does.

Rules:
  - status must be one of CLOSED, or empty (read as `unrecorded`)
  - `landed` requires a filled landing_commit; a landed verdict with an empty column is a finding, because the
    verdict is read from the column and the sentence is only a claim
  - the rows written before this contract are listed in tools/dispatch-verdict-baseline.txt; the list may only
    shrink. A row that still needs the exception is fine; a row that no longer needs it must leave the list, and
    a baseline left larger than the tree's need is its own finding.

Exit 0 clean, 1 findings, 2 could not read its input.
"""
import argparse, pathlib, sys

CLOSED = {'landed', 'not-landed', 'returned', 'blocked', 'parked', 'cleared', 'unrecorded'}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dispatch', default='docs/DISPATCH.tsv')
    ap.add_argument('--baseline', default='tools/dispatch-verdict-baseline.txt')
    a = ap.parse_args()
    try:
        lines = pathlib.Path(a.dispatch).read_text(encoding='utf-8').splitlines()
    except OSError as e:
        print('DISPATCH_VERDICT_NOTHING cannot read %s: %s' % (a.dispatch, e))
        return 2
    if not lines:
        print('DISPATCH_VERDICT_NOTHING %s is empty' % a.dispatch)
        return 2
    hdr = lines[0].split('\t')
    try:
        ci, li = hdr.index('status'), hdr.index('landing_commit')
    except ValueError as e:
        print('DISPATCH_VERDICT_NOTHING the header has no such column (%s): %s' % (e, hdr))
        return 2
    base_path = pathlib.Path(a.baseline)
    baseline = set(base_path.read_text(encoding='utf-8').split()) if base_path.exists() else set()
    findings, need, closed, empty = [], set(), 0, 0
    for n, ln in enumerate(lines[1:], start=2):
        if not ln.strip():
            continue
        cells = ln.split('\t')
        if len(cells) <= max(ci, li):
            findings.append('%s:%d ROW_SHORT %d cells' % (a.dispatch, n, len(cells)))
            continue
        card, status, landing = cells[0], cells[ci].strip(), cells[li].strip()
        if status == '':
            empty += 1
            status = 'unrecorded'
        if status not in CLOSED:
            need.add(card)
            if card not in baseline:
                findings.append('%s:%d VERDICT_OPEN %s status=%r' % (a.dispatch, n, card, cells[ci][:60]))
            continue
        closed += 1
        if status == 'landed' and not landing:
            findings.append('%s:%d LANDED_WITHOUT_COMMIT %s the verdict says landed and landing_commit is empty'
                            % (a.dispatch, n, card))
    for card in sorted(baseline - need):
        findings.append('%s BASELINE_STALE %s the row no longer needs the exception' % (a.baseline, card))
    for f in findings:
        print(f)
    print('DISPATCH_VERDICT rows=%d closed=%d unrecorded=%d open=%d grandfathered=%d baseline=%d findings=%d'
          % (len([l for l in lines[1:] if l.strip()]), closed, empty, len(need), len(need & baseline), len(baseline), len(findings)))
    print('DISPATCH_VERDICT_RED' if findings else 'DISPATCH_VERDICT_OK')
    return 1 if findings else 0

if __name__ == '__main__':
    sys.exit(main())
