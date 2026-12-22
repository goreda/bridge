#!/usr/bin/env python3
"""implement-scale-refusal-names-which-bound: the negative arms, applied to whichever capture the acceptance was given.

Every arm is one field edit on the capture's own rows, so the same arm measures the packet's synthetic capture and a
product run given to `bash run.sh`. An arm that cannot be applied - the capture carries no row the edit needs - exits 3
and names the row it wanted: an arm that silently did nothing would report a green it did not earn.
"""
import pathlib
import sys

USAGE = 'usage: mutate.py <arm> <capture>  (arm = arm1..arm4, arm4 empties the capture)'
CLAMP = 'ARITHMETIC target = max(minScale, min(maxScale, target))'


def split(line):
    return line.split()[0], [t.split('=', 1) for t in line.split()[1:]]


def join(head, kvs):
    return ' '.join([head] + ['%s=%s' % (k, v) for k, v in kvs])


def get(kvs, key):
    for k, v in kvs:
        if k == key:
            return v
    return None


def put(kvs, **kw):
    return [[k, str(kw[k]) if k in kw else v] for k, v in kvs]


def main(argv):
    if len(argv) != 3:
        print(USAGE, file=sys.stderr)
        return 2
    arm, path = argv[1], argv[2]
    lines = pathlib.Path(path).read_text(encoding='utf-8').splitlines()
    rows = [(i,) + split(l) for i, l in enumerate(lines) if l.strip().startswith('CALL ')]
    arith = [i for i, l in enumerate(lines) if l.strip().startswith('ARITHMETIC ')]

    def unsatisfiable(what):
        print('MUTATION-UNSATISFIABLE %s: %s' % (arm, what), file=sys.stderr)
        raise SystemExit(3)

    def need(what, pred):
        for i, head, kvs in rows:
            if pred(kvs):
                return i, head, kvs
        unsatisfiable('the capture carries no %s row' % what)

    def is_accepted(kvs):
        return (get(kvs, 'outcome') or '').startswith('scale(')

    if arm == 'arm4':                      # no row at all: every check has to be red on its own evidence condition
        lines = []
    elif arm == 'arm1':                    # a bound case names the other bound
        i, head, kvs = need('above-maximum', lambda k: get(k, 'case') == 'above-maximum'
                            or (get(k, 'reason') or '').startswith('aboveMaximum('))
        lines[i] = join(head, put(kvs, reason='belowMinimum(%s)' % get(kvs, 'target')))
    elif arm == 'arm2':                    # the shipped read answers a value of its own
        i, head, kvs = need('accepted', is_accepted)
        value = get(kvs, 'outcome')[len('scale('):-1]
        try:
            other = '%g' % (float(value) + 0.05)
        except ValueError:
            unsatisfiable('the accepted row carries no numeric outcome=%r' % get(kvs, 'outcome'))
        lines[i] = join(head, put(kvs, shipped=other))
    elif arm == 'arm3':                    # the accepted target is a clamp, not the shipped arithmetic
        if not arith:
            unsatisfiable('the capture carries no ARITHMETIC line')
        lines[arith[-1]] = CLAMP
    else:
        print(USAGE, file=sys.stderr)
        return 2
    out = '\n'.join(lines)
    sys.stdout.write(out + ('\n' if out else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
