"""Cue selection: which cue is on screen at a read point, and which are suppressed.

The rule this models, as written against the product:

    SubtitleSchedule.activeCue (Sources/GorAVCore/SubtitleSchedule.swift:128-133) and
    SubtitlePlan.overlay (Sources/GorAVCore/SubtitlePlan.swift:426-440) pick the latest-starting cue
    covering the read point, report the rest in suppressedCueIndices, never stack or merge, and on
    equal starts the first in track order wins.

No product source is carried in this packet: the two references are citations, and the model below
is written from the rule, not copied from the code.
"""


def load(text):
    """Cues as (track, start, end, text), in track order then file order."""
    rows = [ln.split("\t") for ln in text.strip().split("\n")[1:] if ln.strip()]
    cues = [(int(r[0]), float(r[1]), float(r[2]), r[3]) for r in rows]
    return sorted(cues, key=lambda c: c[0])


def covering(cues, pts):
    """Cues whose interval covers the read point: start <= pts < end. A zero-length cue never does."""
    return [c for c in cues if c[0 + 1] <= pts < c[2]]


def active(text, pts):
    """The one cue on screen: latest start wins, and on equal starts the first in track order."""
    cs = covering(load(text), pts)
    if not cs:
        return "NONE"
    winner = min(cs, key=lambda c: (-c[1], c[0]))
    return winner[3]


def suppressed(text, pts):
    """Every covering cue except the winner, named in track order. Nothing else is named."""
    cs = covering(load(text), pts)
    if not cs:
        return "NONE"
    winner = min(cs, key=lambda c: (-c[1], c[0]))
    losers = [c for c in cs if c is not winner]
    return "|".join(c[3] for c in sorted(losers, key=lambda c: c[0])) or "NONE"


def stacks(text, pts):
    """Never stack or merge: the answer is one cue, so this is always a single name."""
    return "SINGLE" if "|" not in active(text, pts) else "STACKED"


RULES = {"active": active, "suppressed": suppressed, "stacks": stacks}
