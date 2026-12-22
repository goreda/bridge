#!/usr/bin/env python3
"""The five arms of review-the-token-ledger-transition-table as one-field edits.

usage: mutate.py <arm> <capture>
"""
import sys

ORDER = ['idx', 'res', 'start', 'state', 'op', 'answer', 'after']
EDITS = {'arm1': ('5', {'after': 'reserved'}), 'arm4': ('3', {'start': 'yes'})}
DROP = {'arm2': ('6',), 'arm3': ('2', '4', '5')}


def main(argv):
    if len(argv) != 3:
        print('usage: mutate.py <arm> <capture>', file=sys.stderr)
        return 2
    arm, path = argv[1], argv[2]
    text = open(path, encoding='utf-8').read()
    if arm == 'arm5':
        sys.stdout.write('')
        return 0
    out, touched = [], 0
    for line in text.split('\n'):
        if line.startswith('CALL '):
            d = dict(p.split('=', 1) for p in line.split()[1:])
            if arm in DROP and d.get('idx') in DROP[arm]:
                continue
            if arm in EDITS and d.get('idx') == EDITS[arm][0]:
                d.update(EDITS[arm][1]); touched += 1
                line = 'CALL ' + ' '.join('%s=%s' % (k, d[k]) for k in ORDER if k in d)
        out.append(line)
    if arm in EDITS and not touched:
        return 1
    kept = sum(1 for l in out if l.startswith('CALL '))
    out = [('EVIDENCE rows=%d' % kept) if l.startswith('EVIDENCE rows=') else l for l in out]
    sys.stdout.write('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
