#!/usr/bin/env python3
"""implement-ass-packet-refusals-name-their-guard: the negative arms, applied to whichever capture the acceptance was given.

Every arm is one field edit on the capture's own rows, so the same arm measures the packet's synthetic capture and any
capture given to `bash run.sh`. An arm that cannot be applied - the capture carries no row the edit needs - exits 3
and names the row it wanted: an arm that silently did nothing would report a green it did not earn.
"""
import pathlib
import subprocess
import sys

USAGE = 'usage: mutate.py <arm> <capture>  (arm = arm1..arm7, arm4 empties the capture)'
HERE = pathlib.Path(__file__).resolve().parent
MODEL = HERE / 'model' / 'guards.py'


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

    def unsatisfiable(what):
        print('MUTATION-UNSATISFIABLE %s: %s' % (arm, what), file=sys.stderr)
        raise SystemExit(3)

    def need(what, pred):
        for i, head, kvs in rows:
            if pred(kvs):
                return i, head, kvs
        unsatisfiable('the capture carries no %s row' % what)

    def case_of(kvs):
        return get(kvs, 'reason') or ''

    def other_case(than):
        for _i, _h, kvs in rows:
            r = case_of(kvs)
            if r and r != than and r != 'notUTF8':
                return r
        unsatisfiable('the capture carries only the case %r, so no other case can be named' % than)

    def model_answer(violates):
        run = subprocess.run([sys.executable, str(MODEL), violates], capture_output=True, text=True)
        if run.returncode != 0 or not run.stdout.strip():
            unsatisfiable('the guard-order model could not answer for violates=%r' % violates)
        return run.stdout.strip()

    if arm == 'arm4':                      # no row at all: every check has to be red on its own evidence condition
        lines = []
    elif arm == 'arm1':                    # the decode entry reports another guard's case than the one that refused
        i, head, kvs = need('refusal other than the decode entry\'s own',
                            lambda k: get(k, 'outcome') == 'refused' and case_of(k) != 'notUTF8')
        lines[i] = join(head, put(kvs, checked='assRefused(%s)' % other_case(case_of(kvs))))
    elif arm == 'arm2':                    # the shipped read answers cues for a refusal
        i, head, kvs = need('refusal', lambda k: get(k, 'outcome') == 'refused')
        lines[i] = join(head, put(kvs, shipped='cues(1)'))
    elif arm == 'arm3':                    # the guard order is not the shipped one
        i, head, kvs = need('payload that breaks two rules', lambda k: ',' in (get(k, 'violates') or ''))
        answer = model_answer(get(kvs, 'violates'))
        wrong = 'notUTF8' if answer != 'notUTF8' else 'headerFormatUnavailable'
        lines[i] = join(head, put(kvs, fired=wrong))
    elif arm == 'arm6':                    # the payload without a Format line parses to nothing
        # The desk's synthetic capture marks the row in `violates=header`, and a capture may name it in `case`; the same
        # reading as the checker.
        i, head, kvs = need('payload with no usable Format line',
                            lambda k: 'header' in (get(k, 'violates') or '').split(',')
                            or 'format' in (get(k, 'case') or '').lower()
                            or 'header' in (get(k, 'case') or '').lower())
        lines[i] = join(head, put(kvs, cues='0', shipped='cues(0)'))
    elif arm == 'arm5':                    # one guard's case goes missing and another is claimed twice
        # The row has to be the only one that answers its case, or the case would survive in another row and the
        # capture would still carry all four (a two-rule row can answer the same case).
        seen_cases = [case_of(k) for _i, _h, k in rows
                      if get(k, 'outcome') == 'refused' and case_of(k) != 'notUTF8']
        i, head, kvs = need('refusal whose case no other row answers',
                            lambda k: get(k, 'outcome') == 'refused' and ',' not in (get(k, 'violates') or '')
                            and case_of(k) != 'notUTF8' and seen_cases.count(case_of(k)) == 1)
        taken = other_case(case_of(kvs))
        lines[i] = join(head, put(kvs, reason=taken))
    elif arm == 'arm7':                    # the field-count refusal names a number that is not the count its guard reported
        i, head, kvs = need('payload the field-count guard refused',
                            lambda k: 'field-count' in (get(k, 'violates') or '').split(',')
                            and (get(k, 'fired') or '').startswith('fieldCountMismatch('))
        fired = get(kvs, 'fired')
        n = fired[len('fieldCountMismatch('):-1]
        if not n.isdigit():
            unsatisfiable('the field-count guard reported no number (%r)' % fired)
        lines[i] = join(head, put(kvs, reason='fieldCountMismatch(%d)' % (int(n) + 4)))
    else:
        print(USAGE, file=sys.stderr)
        return 2
    out = '\n'.join(lines)
    sys.stdout.write(out + ('\n' if out else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
