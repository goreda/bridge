#!/usr/bin/env python3
"""The desk's model of the guard order over a payload's broken rules: it prints the guard that answers."""
import sys

ORDER = [
    ('utf8', 'notUTF8'),
    ('header', 'headerFormatUnavailable'),
    ('text', 'textFieldNotLastOrRepeated'),
    ('two-events', 'moreThanOneEvent'),
    ('field-count', 'fieldCountMismatch'),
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
