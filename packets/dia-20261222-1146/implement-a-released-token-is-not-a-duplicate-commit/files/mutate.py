#!/usr/bin/env python3
"""The five arms of implement-a-released-token-is-not-a-duplicate-commit as one-field edits.

usage: mutate.py <arm> <capture>
"""
import sys

ORDER = ['idx', 'state', 'op', 'answer']
EDITS = {'arm1': (3, {'answer': 'duplicateToken'}), 'arm2': (2, {'answer': 'releasedToken'}), 'arm3': (4, {'answer': 'releasedToken'})}


def main(argv):
    if len(argv) != 3:
        print('usage: mutate.py <arm> <capture>', file=sys.stderr)
        return 2
    arm, path = argv[1], argv[2]
    text = open(path, encoding='utf-8').read()
    if arm == 'arm5':
        sys.stdout.write('')
        return 0
    if arm == 'arm4':
        head, rest = text.split('EVIDENCE rows=', 1)
        count, tail = rest.split('\n', 1)
        try:
            sys.stdout.write('%sEVIDENCE rows=%d\n%s' % (head, int(count) - 1, tail))
        except ValueError:
            return 1
        return 0
    if arm not in EDITS:
        print('unknown arm %r' % arm, file=sys.stderr)
        return 1
    idx, edit = EDITS[arm]
    out, touched = [], 0
    for line in text.split('\n'):
        if line.startswith('CALL '):
            d = dict(p.split('=', 1) for p in line.split()[1:])
            if d.get('idx') == str(idx):
                d.update(edit); touched += 1
                line = 'CALL ' + ' '.join('%s=%s' % (k, d[k]) for k in ORDER if k in d)
        out.append(line)
    if not touched:
        return 1
    sys.stdout.write('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
