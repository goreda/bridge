#!/usr/bin/env python3
"""implement-packet-outcome-names-why-no-cue: the negative arms, applied to whichever capture the acceptance was given.

Every arm is one field edit on the capture's own rows, so the same arm measures the packet's synthetic capture and a
product run given to `bash run.sh`. An arm that cannot be applied - the capture carries no row the edit needs - exits 3
and names the row it wanted: an arm that silently did nothing would report a green it did not earn.
"""
import pathlib
import sys

USAGE = 'usage: mutate.py <arm> <capture>  (arm = arm1..arm9, arm4 empties the capture)'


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
    seqs = [i for i, l in enumerate(lines) if l.strip().startswith('SEQ ')]

    def need(what, pred):
        for i, head, kvs in rows:
            if pred(kvs):
                return i, head, kvs
        print('MUTATION-UNSATISFIABLE %s: the capture carries no %s row' % (arm, what), file=sys.stderr)
        raise SystemExit(3)

    def served(k):
        return get(k, 'registered') == 'yes' and get(k, 'selected') == 'yes'

    def unselected(k):
        return get(k, 'registered') == 'yes' and get(k, 'selected') == 'no'

    def resequence():
        # read the calls back off the lines, not off the parse taken before the edit: a total computed from the
        # capture as it was would leave the sum check red beside the arm's own check, and the arm would measure two.
        total = 0
        for line in lines:
            if not line.strip().startswith('CALL '):
                continue
            v = get(split(line)[1], 'consumed') or ''
            if v.isdigit():
                total += int(v)
        for i in seqs:
            lines[i] = 'SEQ consumed=%d' % total
        return total

    def events_of(kvs):
        v = get(kvs, 'events') or ''
        if not v.isdigit():
            print('MUTATION-UNSATISFIABLE %s: the served row carries no numeric events=' % arm, file=sys.stderr)
            raise SystemExit(3)
        return int(v)

    if arm == 'arm4':                      # no row at all: every check has to be red on its own evidence condition
        lines = []
    elif arm == 'arm1':                    # a refusal answers the other case
        i, head, kvs = need('registered but not selected', unselected)
        lines[i] = join(head, put(kvs, reason='unknownStream(%s)' % get(kvs, 'idx')))
    elif arm == 'arm2':                    # the unselected counter does not move
        i, head, kvs = need('registered but not selected', unselected)
        lines[i] = join(head, put(kvs, counters='none'))
    elif arm == 'arm3':                    # the shipped read answers other events than the named read
        i, head, kvs = need('served', served)
        lines[i] = join(head, put(kvs, shipped='events(%d)' % (events_of(kvs) - 1)))
    elif arm == 'arm5':                    # the named read takes its answer from a field
        i, head, kvs = need('served', served)
        lines[i] = join(head, put(kvs, outcome='refused'))
    elif arm == 'arm6':                    # the cues carry another stream's identity
        i, head, kvs = need('served', served)
        lines[i] = join(head, put(kvs, track='%s-other' % get(kvs, 'stream')))
    elif arm == 'arm7':                    # a refusal consumes a slot
        i, head, kvs = need('refused', lambda k: get(k, 'outcome') == 'refused')
        lines[i] = join(head, put(kvs, consumed='1'))
        resequence()
    elif arm == 'arm8':                    # the sequence total is not the sum of the calls
        if not seqs:
            print('MUTATION-UNSATISFIABLE arm8: the capture carries no SEQ line', file=sys.stderr)
            raise SystemExit(3)
        total = 0
        for _i, _h, kvs in rows:
            v = get(kvs, 'consumed') or ''
            if v.isdigit():
                total += int(v)
        lines[seqs[-1]] = 'SEQ consumed=%d' % (total + 1)
    elif arm == 'arm9':                    # a served call consumes fewer slots than it answered
        i, head, kvs = need('served', served)
        lines[i] = join(head, put(kvs, consumed=str(events_of(kvs) - 1)))
        resequence()
    else:
        print(USAGE, file=sys.stderr)
        return 2
    out = '\n'.join(lines)
    sys.stdout.write(out + ('\n' if out else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
