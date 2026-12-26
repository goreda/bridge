#!/usr/bin/env python3
"""A re-granted clearance must name the ref it was granted for.

Rule 45 says a clearance is bound to one exact ref. A human row that grants one again at a re-cut is the only way a
clearance crosses a change of ref, so that row has to carry the ref by name - otherwise it does not say which cut it
covers. On 2026-12-26 one such row carried prose instead of a ref, and the desk had to settle it by comparing dates;
a date is a fallback for one case, never a rule.

Usage: tools/check-clearance-regrant.py [--clearance PATH]
Exit: 0 = every re-grant row names a full ref, 1 = one does not, 2 = the ledger could not be read.
"""
import csv
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
REGRANT = re.compile(r'(?i)(cleared by hand|granted again|regrant)')


def main(argv):
    path = ROOT / 'docs/bridge/CLEARANCE.tsv'
    if '--clearance' in argv:
        path = pathlib.Path(argv[argv.index('--clearance') + 1])
    if not path.is_file():
        print('REGRANT_LEDGER_UNREADABLE %s' % path)
        return 2
    rows = list(csv.DictReader(open(path, encoding='utf-8'), delimiter='\t'))
    grants = bad = 0
    for n, r in enumerate(rows, 2):
        note = r.get('note') or ''
        if not REGRANT.search(note):
            continue
        grants += 1
        ref = (r.get('cleared_ref') or '').strip().lower()
        if not re.fullmatch(r'[0-9a-f]{40}', ref):
            print('REGRANT_NO_REF %s line=%d: the row grants a clearance again and names no full ref (%r), so it '
                  'does not say which cut it covers' % ((r.get('card') or '').strip(), n, ref[:50]))
            bad += 1
    print('CLEARANCE_REGRANT rows=%d regrants=%d without_ref=%d' % (len(rows), grants, bad))
    if bad:
        print('CLEARANCE_REGRANT_RED without_ref=%d' % bad)
        return 1
    print('CLEARANCE_REGRANT_OK without_ref=0')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
