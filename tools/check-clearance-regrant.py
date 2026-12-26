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
    pins = {}
    dispatch = ROOT / 'docs/DISPATCH.tsv'
    for r in csv.DictReader(open(dispatch, encoding='utf-8'), delimiter='\t'):
        card = (r.get('card') or '').strip()
        pin = (r.get('packet_commit') or '').strip().lower()
        if card and pin:
            pins.setdefault(card, set()).add(pin)
    grants = no_ref = not_pin = 0
    for n, r in enumerate(rows, 2):
        note = r.get('note') or ''
        if not REGRANT.search(note):
            continue
        grants += 1
        ref = (r.get('cleared_ref') or '').strip().lower()
        card = (r.get('card') or '').strip()
        if not re.fullmatch(r'[0-9a-f]{40}', ref):
            print('REGRANT_NO_REF %s line=%d: the row grants a clearance again and names no full ref (%r), so it '
                  'does not say which cut it covers' % (card, n, ref[:50]))
            no_ref += 1
            continue
        # The second arm: a ref of the right shape is not the right ref. This gate now measures both conditions in
        # one place, because two gates that each look green can still leave the gap between them to one function's
        # good manners - and the desk has been wrong about "one covers the other" four times today.
        if pins.get(card) and ref not in pins[card]:
            print('REGRANT_NOT_PIN %s line=%d: the row grants a clearance at %s and the card is pinned at %s, so the '
                  'grant names a cut the row does not carry' % (card, n, ref[:12], ','.join(sorted(x[:12] for x in pins[card]))))
            not_pin += 1
    print('CLEARANCE_REGRANT rows=%d regrants=%d without_ref=%d not_pin=%d' % (len(rows), grants, no_ref, not_pin))
    if no_ref or not_pin:
        print('CLEARANCE_REGRANT_RED without_ref=%d not_pin=%d' % (no_ref, not_pin))
        return 1
    print('CLEARANCE_REGRANT_OK without_ref=0')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
