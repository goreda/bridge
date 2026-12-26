"""One rule for what a clearance row's state is, so every tool that derives the column derives it the same way.

Rule 45: a clearance is bound to one exact ref. A re-grant row is the only way a clearance crosses a change of ref,
and it is a clearance only when it names the ref of the dispatch row it covers - a well-formed ref is a shape, not a
match (main, 2026-12-26 22:01). Two tools derived this field: the column sync tested the shape, the re-grant check
tested membership, and 1ns found the column still accepting a ref that was never the row's pin (2026-12-26 22:17).
"""
import re

FULL_REF = re.compile(r'^[0-9a-f]{40}$')
REGRANT = re.compile(r'(?i)(cleared by hand|granted again|regrant)')


DEAD_STATUS = ('superseded', 'void', 'withdrawn')


def split_pins(dispatch_rows):
    """(live, superseded) per card from the dispatch rows.

    A pin another row supersedes - or the pin of a row whose status says it is no longer sending - is a ref that
    says which cut the card once had, not which cut a row sends now. The set and the row are not the same thing
    (main, 2026-12-26 22:24), so the reduction lives here and every caller takes its pins from it.
    """
    live, dead = {}, {}
    for r in dispatch_rows:
        card = (r.get('card') or '').strip()
        pin = (r.get('packet_commit') or '').strip().lower()
        if not card or not pin:
            continue
        live.setdefault(card, set()).add(pin)
        if (r.get('status') or '').strip() in DEAD_STATUS:
            dead.setdefault(card, set()).add(pin)
        sup = (r.get('superseded_packet_commit') or '').strip().lower()
        if sup:
            dead.setdefault(card, set()).add(sup)
    for card, pins in dead.items():
        live[card] = live.get(card, set()) - pins
    return live, dead


def is_regrant(note):
    return bool(REGRANT.search(note or ''))


def shape_ok(ref):
    return bool(FULL_REF.match((ref or '').strip().lower()))


def in_pins(ref, pins):
    return (ref or '').strip().lower() in (pins or set())


def regrant_state(ref, pins):
    """The state a re-grant row carries: cleared only at a full ref that is one of the covered row's pins."""
    return 'cleared' if shape_ok(ref) and in_pins(ref, pins) else 'not-asked'
