#!/usr/bin/env python3
"""A re-granted clearance must name the ref of the dispatch row it covers.

Rule 45 says a clearance is bound to one exact ref. A human row that grants one again at a re-cut is the only way a
clearance crosses a change of ref, so that row has to carry the ref by name - otherwise it does not say which cut it
covers. On 2026-12-26 one such row carried prose instead of a ref, and the desk had to settle it by comparing dates;
a date is a fallback for one case, never a rule.

Main, 2026-12-26 22:01: a card's pin set and a row's ref are not the same thing. The set says what the card has
seen; the row says what was sent that time. A clearance is a claim about the second, so a re-grant is checked
against the ref of a dispatch row, not against any pin the card ever carried: a ref that belongs to the card does
not prove that this row's exact ref was the one examined. Where the card carries two live pins the row cannot say
which dispatch it covers, and that is refused rather than guessed.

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
    superseded = {}
    dispatch = ROOT / 'docs/DISPATCH.tsv'
    drows = list(csv.DictReader(open(dispatch, encoding='utf-8'), delimiter='\t'))
    for r in drows:
        card = (r.get('card') or '').strip()
        pin = (r.get('packet_commit') or '').strip().lower()
        if not card or not pin:
            continue
        pins.setdefault(card, set()).add(pin)
        # A pin another row supersedes is a ref that is no longer the row's: naming it says which cut the card had,
        # not which cut this row sent.
        if (r.get('status') or '').strip() in ('superseded', 'void', 'withdrawn'):
            superseded.setdefault(card, set()).add(pin)
        sup = (r.get('superseded_packet_commit') or '').strip().lower()
        if sup:
            superseded.setdefault(card, set()).add(sup)
    grants = no_ref = not_pin = sup_ref = ambiguous = 0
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
        if not pins.get(card):
            print('REGRANT_NO_DISPATCH_ROW %s line=%d: no dispatch row for this card carries a pin, so the grant has no '
                  'row to bind to' % (card, n))
            not_pin += 1
            continue
        if ref not in pins[card]:
            print('REGRANT_NOT_PIN %s line=%d: the row grants a clearance at %s and the card is pinned at %s, so the '
                  'grant names a cut the row does not carry' % (card, n, ref[:12], ','.join(sorted(x[:12] for x in pins[card]))))
            not_pin += 1
            continue
        live = pins.get(card, set()) - superseded.get(card, set())
        if ref in superseded.get(card, set()):
            print('REGRANT_SUPERSEDED_REF %s line=%d: the row grants a clearance at %s, a pin another dispatch row of '
                  'this card supersedes; the grant names a cut that row no longer sends'
                  % (card, n, ref[:12]))
            sup_ref += 1
            continue
        if len(live) > 1:
            print('REGRANT_AMBIGUOUS_ROW %s line=%d: the card carries %d live pins (%s) and the row does not say which '
                  'dispatch it covers, so the grant cannot be bound to one ref'
                  % (card, n, len(live), ','.join(sorted(x[:12] for x in live))))
            ambiguous += 1
    print('CLEARANCE_REGRANT rows=%d regrants=%d without_ref=%d not_pin=%d superseded_ref=%d ambiguous_row=%d'
          % (len(rows), grants, no_ref, not_pin, sup_ref, ambiguous))
    if no_ref or not_pin or sup_ref or ambiguous:
        print('CLEARANCE_REGRANT_RED without_ref=%d not_pin=%d superseded_ref=%d ambiguous_row=%d'
              % (no_ref, not_pin, sup_ref, ambiguous))
        return 1
    print('CLEARANCE_REGRANT_OK without_ref=0')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
