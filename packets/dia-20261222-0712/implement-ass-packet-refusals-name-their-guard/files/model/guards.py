#!/usr/bin/env python3
"""The desk's model of the ASS packet guard order: it takes the rules a payload breaks and prints the guard that answers.

The acceptance runs this: a capture that claims a different guard fired is a capture that does not match the shipped order,
so the checker runs the model for every payload that breaks more than one rule instead of trusting the capture's `fired=`.

`header` is not a guard here: measured at the base bytes, a payload with no usable Format line is parsed with the default
Format the decoder adds, so it never reaches a refusal (main, 2026-12-22 08:27).
"""
import sys

ORDER = [
    ('utf8', 'notUTF8'),
    ('text', 'textFieldNotLastOrRepeated'),
    ('two-events', 'moreThanOneEvent'),
    ('field-count', 'fieldCountMismatch'),
    ('reparse', 'reparseNotOneCue'),
]


def first_fired(violates):
    broken = [v for v in violates.split(',') if v]
    for rule, case in ORDER:
        if rule in broken:
            return case
    return None


if __name__ == '__main__':
    if len(sys.argv) != 2:
        print('usage: guards.py <violates>', file=sys.stderr)
        raise SystemExit(2)
    print(first_fired(sys.argv[1]) or 'none')
