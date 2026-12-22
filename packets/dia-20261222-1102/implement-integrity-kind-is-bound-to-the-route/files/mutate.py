#!/usr/bin/env python3
"""The five arms of implement-integrity-kind-is-bound-to-the-route as one-field edits.

usage: mutate.py <arm> <capture>
"""
import sys

ORDER = ['idx', 'route', 'integrity', 'verdict', 'saw']
EDITS = {'arm1': (1, {'integrity': 'labelB'}), 'arm2': (3, {'saw': '-'})}
DROP = {'arm3': ('2', '4')}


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
    if arm == 'arm3':
        out = [l for l in text.split('\n')
               if not (l.startswith('CALL ') and any(('idx=%s ' % d) in l for d in DROP[arm]))]
        kept = sum(1 for l in out if l.startswith('CALL '))
        out = [('EVIDENCE rows=%d' % kept) if l.startswith('EVIDENCE rows=') else l for l in out]
        sys.stdout.write('\n'.join(out))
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
