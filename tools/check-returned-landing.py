#!/usr/bin/env python3
"""A row that says `returned` names the commit it landed in, or says `returned-unlanded`.

Measured 2026-12-23 01:09: of the 147 rows dated 2026-12-20 or later whose status said `returned`, 147 carried an empty
landing_commit and an empty verified_at. The ledger could not tell a card that came back from a card that is running.

  returned           the code is in a tree: landing_commit and verified_at are both filled.
  returned-unlanded  the card came back and no commit carries it yet: both stay empty.

Refused: `returned` with either field empty, and `returned-unlanded` with a landing_commit filled.
usage: tools/check-returned-landing.py [--json]
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PATH = 'docs/DISPATCH.tsv'


def main(argv):
    rows = (ROOT / PATH).read_text(encoding='utf-8').split('\n')
    i = {k: n for n, k in enumerate(rows[0].split('\t'))}
    si, li, vi = i['status'], i['landing_commit'], i['verified_at']
    landed = unlanded = fail = 0
    problems = []
    for n, line in enumerate(rows[1:], 2):
        if not line.strip():
            continue
        c = line.split('\t')
        if len(c) <= max(si, li, vi):
            continue
        st = c[si].strip()
        has = bool(c[li].strip()) and bool(c[vi].strip())
        if st.startswith('returned-unlanded'):
            if has:
                fail += 1
                problems.append((n, c[0], 'says returned-unlanded and carries landing_commit %s' % c[li].strip()))
            else:
                unlanded += 1
        elif st.lower().startswith('returned'):
            if has:
                landed += 1
            else:
                fail += 1
                problems.append((n, c[0], 'says returned with an empty landing_commit or verified_at'))
    if '--json' in argv:
        print(json.dumps({'landed': landed, 'returned_unlanded': unlanded, 'fail': fail}))
    else:
        for n, card, why in problems:
            print('RETURNED_LANDING_FAIL %s:%d %s: %s' % (PATH, n, card, why))
        print('RETURNED_LANDING %s landed=%d returned_unlanded=%d fail=%d'
              % ('OK' if fail == 0 else 'RED', landed, unlanded, fail))
    return 0 if fail == 0 else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv))
