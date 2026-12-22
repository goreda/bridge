#!/usr/bin/env python3
"""implement-ass-packet-refusals-name-their-guard: the negative arms, applied to whichever capture the acceptance was given.

Every arm is one field edit on the capture's own rows, so the same arm measures the packet's synthetic capture and any
capture given to `bash run.sh`. An arm that cannot be applied - the capture carries no row the edit needs - exits 3
and names the row it wanted: an arm that silently did nothing would report a green it did not earn.
"""
import pathlib
import subprocess
import sys

USAGE = 'usage: mutate.py <arm> <capture>  (arm = arm1..arm19, arm4 empties the capture)'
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

    def case_name(value):
        v = value or ''
        if v.startswith('assRefused(') and v.endswith(')'):
            v = v[len('assRefused('):-1]
        return v.split('(', 1)[0]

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
    elif arm in ('arm7', 'arm8'):
        # The field-count refusal's number is moved off the count of the payload's own fields. arm7 moves the named read
        # alone; arm8 moves the named read and the decode entry together, so the capture agrees with itself and only the
        # payload can say both are wrong.
        i, head, kvs = need('payload the field-count guard refused',
                            lambda k: (get(k, 'fired') or '').startswith('fieldCountMismatch('))
        ordinal = [j for j, l in enumerate(lines) if l.strip().startswith('CALL ')].index(i) + 1
        text = None
        for l in lines:
            if l.strip().startswith('PAYLOAD '):
                kv = dict(t.split('=', 1) for t in l.split()[1:] if '=' in t)
                if kv.get('row') == str(ordinal):
                    text = kv.get('text', '')
        if text is None:
            unsatisfiable('the capture carries no payload for the field-count row, so its count cannot be moved off one')
        wrong = 'fieldCountMismatch(%d)' % (len(text.split(',')) + 4)
        if arm == 'arm7':
            lines[i] = join(head, put(kvs, reason=wrong))
        else:
            lines[i] = join(head, put(kvs, reason=wrong, checked='assRefused(%s)' % wrong))
    elif arm == 'arm9':                    # a single-rule refusal names a guard other than the one its rule gives
        i, head, kvs = need('refusal that breaks one rule', lambda k: (get(k, 'violates') or '') == 'text')
        lines[i] = join(head, put(kvs, fired='moreThanOneEvent'))
    elif arm == 'arm10':                   # the fired value only starts with the model's answer
        i, head, kvs = need('payload that breaks two rules', lambda k: ',' in (get(k, 'violates') or ''))
        lines[i] = join(head, put(kvs, fired=model_answer(get(kvs, 'violates')) + 'Extra'))
    elif arm == 'arm11':                   # the decode entry answers the bare case, without the refusal wrapper
        i, head, kvs = need('refusal other than the decode entry\'s own',
                            lambda k: get(k, 'outcome') == 'refused' and case_of(k) != 'notUTF8')
        lines[i] = join(head, put(kvs, checked=case_name(case_of(kvs))))
    elif arm == 'arm12':                   # a whole category is missing from the capture
        drop = [j for j, l in enumerate(lines)
                if l.strip().startswith('CALL ') and (get(split(l)[1], 'violates') or '') == 'reparse']
        if not drop:
            unsatisfiable('the capture carries no reparse row to drop')
        del lines[drop[0]]
    elif arm in ('arm13', 'arm14'):
        # The payload and the guard disagree about how many fields it had: arm13 a payload of ten beside a count of five,
        # arm14 a payload of three beside a count of five.
        i, head, kvs = need('payload the field-count guard refused',
                            lambda k: (get(k, 'fired') or '').startswith('fieldCountMismatch('))
        ordinal = [j for j, l in enumerate(lines) if l.strip().startswith('CALL ')].index(i) + 1
        want = 10 if arm == 'arm13' else 3
        hit = 0
        for j, l in enumerate(lines):
            if l.strip().startswith('PAYLOAD '):
                kv = dict(t.split('=', 1) for t in l.split()[1:] if '=' in t)
                if kv.get('row') == str(ordinal):
                    kv['text'] = ','.join('f%d' % k for k in range(1, want + 1))
                    lines[j] = ' '.join(['PAYLOAD'] + ['%s=%s' % (a, b) for a, b in kv.items()])
                    hit += 1
        if not hit:
            unsatisfiable('the capture carries no payload for the field-count row')
    elif arm == 'arm15':                   # the only row the field-count guard wins is replaced by a copy of another row
        drop = [j for j, l in enumerate(lines)
                if l.strip().startswith('CALL ') and (get(split(l)[1], 'violates') or '') == 'field-count']
        copy = [l for l in lines
                if l.strip().startswith('CALL ') and (get(split(l)[1], 'violates') or '') == 'text,field-count']
        if not drop or not copy:
            unsatisfiable('the capture carries no single field-count row or no two-rule row to copy')
        lines[drop[0]] = copy[0]
    elif arm == 'arm16':                   # an argumentless guard is given an argument
        i, head, kvs = need('refusal whose guard takes no argument',
                            lambda k: (get(k, 'violates') or '') == 'text')
        lines[i] = join(head, put(kvs, fired='textFieldNotLastOrRepeated(1)'))
    elif arm == 'arm17':                   # the counting guard is given an argument that is not a number
        i, head, kvs = need('payload the field-count guard refused',
                            lambda k: (get(k, 'fired') or '').startswith('fieldCountMismatch('))
        lines[i] = join(head, put(kvs, fired='fieldCountMismatch(x)'))
    elif arm in ('arm18', 'arm19'):
        # The decode entry's wrapper is written onto a field that answers the raw case: arm18 on the guard that fired,
        # arm19 on the named read's answer.
        i, head, kvs = need('refusal whose guard takes no argument',
                            lambda k: (get(k, 'violates') or '') == 'text')
        field = 'fired' if arm == 'arm18' else 'reason'
        lines[i] = join(head, put(kvs, **{field: 'assRefused(%s)' % get(kvs, field)}))
    else:
        print(USAGE, file=sys.stderr)
        return 2
    out = '\n'.join(lines)
    sys.stdout.write(out + ('\n' if out else ''))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
