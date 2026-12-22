#!/usr/bin/env python3
"""The eleven arms of review-the-token-ledger-refusal-chain as one-field edits.

usage: mutate.py <arm> <capture>
"""
import sys

ORDER = ['idx', 'res', 'start', 'state', 'op', 'answer', 'after']
EDITS = {
    'arm1': ('5', {'after': 'reserved'}),
    'arm4': ('3', {'start': 'yes'}),
    'arm5': ('3', {'start': 'maybe'}),
    'arm7': ('3', {'state': 'reserved'}),
    'arm8': ('6', {'answer': 'committed'}),
    'arm9': ('5', {'res': 'r4', 'start': 'yes'}),
    'arm10': ('2', {'idx': ''}),
}
DROP = {'arm2': ('6',), 'arm3': ('2', '4', '5')}


def main(argv):
    if len(argv) != 3:
        print('usage: mutate.py <arm> <capture>', file=sys.stderr)
        return 2
    arm, path = argv[1], argv[2]
    text = open(path, encoding='utf-8').read()
    if arm == 'arm11':
        sys.stdout.write('')
        return 0
    rows = [l for l in text.split('\n') if l.startswith('CALL ')]
    if arm == 'arm6':
        # reverse the row numbers inside the first reservation the capture carries
        res = None
        for l in rows:
            d = dict(p.split('=', 1) for p in l.split()[1:])
            if d.get('res'):
                res = d['res']
                break
        mine = [l for l in rows if res and res in l]
        numbers = [dict(p.split('=', 1) for p in l.split()[1:]).get('idx') for l in mine]
        flipped = dict(zip(numbers, reversed(numbers)))
    out, touched = [], 0
    for line in text.split('\n'):
        if line.startswith('CALL '):
            d = dict(p.split('=', 1) for p in line.split()[1:])
            if arm in DROP and d.get('idx') in DROP[arm]:
                continue
            if arm in EDITS and d.get('idx') == EDITS[arm][0]:
                d.update(EDITS[arm][1]); touched += 1
                line = 'CALL ' + ' '.join('%s=%s' % (k, d[k]) for k in ORDER if k in d)
            elif arm == 'arm6' and d.get('idx') in flipped:
                d['idx'] = flipped[d['idx']]; touched += 1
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
