#!/usr/bin/env python3
"""The eight arms of implement-a-failed-load-can-be-retried as one-field edits.

usage: mutate.py <arm> <capture>

Prints the capture with that arm's edit applied, so any capture can be measured without a second packet. The edit is
the same one the arm's fixture carries: one field on one CALL line, and arm8 empties the capture.
"""
import sys

ORDER = ['idx', 'phase', 'fetch', 'attempt', 'memoBefore', 'memoAfter', 'ready', 'outcome', 'second', 'caller', 'named']
EDITS = {
    'arm1': (1, {'memoAfter': 'set'}),
    'arm2': (1, {'ready': 'yes'}),
    'arm3': (2, {'second': 'shared'}),
    'arm4': (4, {'second': 'fresh'}),
    'arm5': (2, {'outcome': 'failed'}),
    'arm6': (2, {'attempt': 'a1'}),
    'arm9': (1, {'caller': 'loaded'}),
}


def main(argv):
    if len(argv) != 3:
        print('usage: mutate.py <arm> <capture>', file=sys.stderr)
        return 2
    arm, path = argv[1], argv[2]
    text = open(path, encoding='utf-8').read()
    if arm == 'arm8':
        sys.stdout.write('')
        return 0
    if arm == 'arm7':
        if 'EVIDENCE rows=' not in text:
            print('arm7 needs an EVIDENCE row', file=sys.stderr)
            return 1
        head, rest = text.split('EVIDENCE rows=', 1)
        count, tail = rest.split('\n', 1)
        try:
            sys.stdout.write('%sEVIDENCE rows=%d\n%s' % (head, int(count) - 1, tail))
        except ValueError:
            print('arm7 needs a numeric EVIDENCE row', file=sys.stderr)
            return 1
        return 0
    if arm not in EDITS:
        print('unknown arm %r' % arm, file=sys.stderr)
        return 1
    idx, edit = EDITS[arm]
    out, touched = [], 0
    for line in text.split('\n'):
        if line.startswith('CALL '):
            parts = line.split()
            fields = dict(p.split('=', 1) for p in parts[1:])
            if fields.get('idx') == str(idx):
                fields.update(edit)
                touched += 1
                line = 'CALL ' + ' '.join('%s=%s' % (k, fields[k]) for k in ORDER if k in fields)
        out.append(line)
    if not touched:
        print('%s names no CALL line with idx=%d' % (arm, idx), file=sys.stderr)
        return 1
    sys.stdout.write('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
