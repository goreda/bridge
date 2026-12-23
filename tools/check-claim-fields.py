#!/usr/bin/env python3
"""Rule 177 gate: every field a card's claim names must appear in the card's own checker.

The card lists the fields its claim is about, one per line, in files/claim-fields.txt. This gate reads that
list and the card's checker (files/check.py or files/check.mjs) and fails when a listed field is absent from
the checker - which is exactly the case that produced today's five re-cuts: a claim about `write`, `n=`, the
straddler or the numeric code, with a checker that never read it.

Usage: python3 tools/check-claim-fields.py <packet dir> [more packet dirs...]
Exit 0 = every listed field is read by the checker.
"""
import pathlib
import sys


def check(packet):
    p = pathlib.Path(packet)
    fields_file = p / 'files' / 'claim-fields.txt'
    if not fields_file.exists():
        return ['no files/claim-fields.txt: a card must list the fields its claim names']
    fields = [l.strip() for l in fields_file.read_text(encoding='utf-8').split('\n') if l.strip() and not l.startswith('#')]
    if not fields:
        return ['files/claim-fields.txt is empty']
    checker = None
    for name in ('files/check.py', 'files/check.mjs'):
        if (p / name).exists():
            checker = (p / name).read_text(encoding='utf-8')
            break
    if checker is None:
        return ['no files/check.py or files/check.mjs: nothing reads the claim']
    problems = []
    for f in fields:
        if f not in checker:
            problems.append('claim field %r is not read by the checker' % f)
    return problems


def main(argv):
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # this gate has no flags, so a -- argument is a caller's mistake and reading it as a path either fails with
    # a confusing message or, worse, scans a directory that does not exist and reports clean.
    _bad = [a for a in argv if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate takes no flags and does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
        sys.exit(2)
    if len(argv) < 2:
        print('usage: check-claim-fields.py <packet dir> [...]', file=sys.stderr)
        return 2
    bad = 0
    for packet in argv[1:]:
        problems = check(packet)
        if problems:
            bad += 1
            for pr in problems:
                print('CLAIM_FIELDS_FAIL %s: %s' % (packet, pr))
    if bad:
        print('CLAIM_FIELDS_RED cards=%d fail=%d' % (len(argv) - 1, bad))
        return 1
    print('CLAIM_FIELDS_OK cards=%d' % (len(argv) - 1))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
