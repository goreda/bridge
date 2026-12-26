"""One rule for what a clearance row's state is, so every tool that derives the column derives it the same way.

Rule 45: a clearance is bound to one exact ref. A re-grant row is the only way a clearance crosses a change of ref,
and it is a clearance only when it names the ref of the dispatch row it covers - a well-formed ref is a shape, not a
match (main, 2026-12-26 22:01). Two tools derived this field: the column sync tested the shape, the re-grant check
tested membership, and 1ns found the column still accepting a ref that was never the row's pin (2026-12-26 22:17).
"""
import re

FULL_REF = re.compile(r'^[0-9a-f]{40}$')
REGRANT = re.compile(r'(?i)(cleared by hand|granted again|regrant)')


def is_regrant(note):
    return bool(REGRANT.search(note or ''))


def shape_ok(ref):
    return bool(FULL_REF.match((ref or '').strip().lower()))


def in_pins(ref, pins):
    return (ref or '').strip().lower() in (pins or set())


def regrant_state(ref, pins):
    """The state a re-grant row carries: cleared only at a full ref that is one of the covered row's pins."""
    return 'cleared' if shape_ok(ref) and in_pins(ref, pins) else 'not-asked'
