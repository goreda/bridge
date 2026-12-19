"""The latest start counts only among cues that cover, and a case name may only use known words.

Two propositions this packet pins:

1. The latest-starting cue wins **among the cues that cover the point**. A zero-length cue that starts
   later than the covering cue covers nothing, so it is not a candidate: it is in neither the drawn
   name nor the suppressed list. A rule that takes the maximum start without filtering by coverage
   answers with the zero-length cue, and that is what the red arm measures.

2. A case name is a claim, and the vocabulary it may use is one list. Every token in a case name must
   be a known region, a known word, or a number. An unrecognised token fails with
   NAME_MISMATCH_unknown instead of falling through to whichever region happened to be recognised.

The selection rule and the region vocabulary are carried from harness-15.

The rule this models, as written against the product:

    SubtitleSchedule.activeCue (Sources/GorAVCore/SubtitleSchedule.swift:128-133) and
    SubtitlePlan.overlay (Sources/GorAVCore/SubtitlePlan.swift:426-440) pick the latest-starting cue
    covering the read point, report the rest in suppressedCueIndices, never stack or merge, and on
    equal starts the first in track order wins. Coverage is start <= pts < end: a cue's own end
    instant is outside it, and its start instant is inside.

The selection model and the region vocabulary below are carried from harness-14 unchanged where they
were already pinned; this packet adds start-order-beats-track-order, the half-open boundary measured
directly, and the boundary regions a case name may claim.

The rule this models, as written against the product:

    SubtitleSchedule.activeCue (Sources/GorAVCore/SubtitleSchedule.swift:128-133) and
    SubtitlePlan.overlay (Sources/GorAVCore/SubtitlePlan.swift:426-440) pick the latest-starting cue
    covering the read point, report the rest in suppressedCueIndices, never stack or merge, and on
    equal starts the first in track order wins. A seek moves the read point; it does not change which
    cue that point selects, and a cue that does not cover the point is named in neither list.

This module also owns the vocabulary that binds a case NAME to what its probe actually measures. A
case named for a region must have its probe inside that region, and the runner checks it: a name that
claims something the probe does not measure is a red case, not a label.

No product source is carried in this packet: the references are citations, and the model below is
written from the rule, not copied from the code.
"""


def load(text):
    """Cues as (track, start, end, text), in track order then file order."""
    rows = [ln.split("\t") for ln in text.strip().split("\n")[1:] if ln.strip()]
    cues = [(int(r[0]), float(r[1]), float(r[2]), r[3]) for r in rows]
    return sorted(cues, key=lambda c: c[0])


def covering(cues, pts):
    """Cues whose interval covers the read point: start <= pts < end. A zero-length cue never does."""
    return [c for c in cues if c[1] <= pts < c[2]]


def winner_of(cs):
    """Latest start wins; on equal starts the first in track order."""
    return min(cs, key=lambda c: (-c[1], c[0]))


def covers(text, pts):
    """Half-open coverage, measured directly: COVERS:<name> or NO_COVERS. The winner is not involved."""
    cs = covering(load(text), pts)
    if not cs:
        return "NO_COVERS"
    return "COVERS:" + winner_of(cs)[3]


def active(text, pts):
    cs = covering(load(text), pts)
    return winner_of(cs)[3] if cs else "NONE"


def suppressed(text, pts):
    cs = covering(load(text), pts)
    if not cs:
        return "NONE"
    win = winner_of(cs)
    losers = [c for c in cs if c is not win]
    return "|".join(c[3] for c in sorted(losers, key=lambda c: c[0])) or "NONE"


def partition(text, pts):
    """Drawn plus suppressed is exactly the covering set: no duplicate, no missing, no extra, and the
    suppressed names stay in track order. Codes only."""
    cs = covering(load(text), pts)
    drawn = active(text, pts)
    sup = suppressed(text, pts)
    named = [] if drawn == "NONE" else [drawn]
    if sup != "NONE":
        named += sup.split("|")
    if len(named) != len(set(named)):
        return "PARTITION_DUP"
    want = sorted(c[3] for c in cs)
    if [w for w in want if w not in named]:
        return "PARTITION_MISSING"
    if [n for n in named if n not in want]:
        return "PARTITION_EXTRA"
    if sup != "NONE":
        order = [c[3] for c in sorted(cs, key=lambda c: c[0]) if c[3] != drawn]
        if sup.split("|") != order:
            return "PARTITION_ORDER"
    return "OK"


def read_points(ops):
    """Every read point in a seek/read sequence, in order."""
    pts = 0.0
    out = []
    for op in ops.split(","):
        op = op.strip()
        if op.startswith("seek:"):
            pts = float(op.split(":", 1)[1])
        elif op == "read":
            out.append(pts)
    return out


def _ops(text, ops):
    """Run a seek/read sequence; return the answer at every read, in order."""
    pts = 0.0
    answers = []
    for op in ops.split(","):
        op = op.strip()
        if op.startswith("seek:"):
            pts = float(op.split(":", 1)[1])
        elif op == "read":
            answers.append(active(text, pts))
        else:
            return ["BADOP"]
    return answers


def after(text, ops):
    answers = _ops(text, ops)
    return answers[-1] if answers else "NOREAD"


def after_suppressed(text, ops):
    pts = 0.0
    for op in ops.split(","):
        op = op.strip()
        if op.startswith("seek:"):
            pts = float(op.split(":", 1)[1])
    return suppressed(text, pts)


def carried(text, ops):
    """SAME when the answer after the last seek equals the answer before it, CHANGED otherwise."""
    answers = _ops(text, ops)
    if len(answers) < 2 or "BADOP" in answers:
        return "SHORT"
    return "SAME" if answers[-1] == answers[-2] else "CHANGED"


RULES = {
    "covers": covers,
    "active": active,
    "suppressed": suppressed,
    "partition": partition,
    "after": after,
    "after_suppressed": after_suppressed,
    "carried": carried,
}
POINT_RULES = {"active", "suppressed", "partition", "covers"}

def unknown_tokens(case_name):
    """Every token in a case name that is neither a known region, a known word, nor a number."""
    out = []
    for token in case_name.split("-"):
        if not token:
            continue
        if token in REGIONS or token in NAME_WORDS:
            continue
        try:
            float(token)
            continue
        except ValueError:
            out.append(token)
    return out


def _points(cues):
    starts = [c[1] for c in cues]
    ends = [c[2] for c in cues]
    return min(starts), max(ends)


def _boundary(cues, pts):
    return any(c[1] == pts or c[2] == pts for c in cues)


def _crossed(cues, pts):
    """True when the covering set has two or more cues and the latest-starting cue is NOT the lowest
    track: the arrangement where start order and track order give different winners, so a rule that
    used track order instead of start order would answer differently."""
    cs = covering(cues, pts)
    if len(cs) < 2:
        return False
    by_start = winner_of(cs)
    by_track = min(cs, key=lambda c: c[0])
    return by_start is not by_track


def seek_precedes_read(ops):
    """True only when a seek comes BEFORE the final read. A case that reads first and seeks after does
    not measure a seek at all, and must not be allowed to say it does. The claim is about the seek that
    precedes the LAST read, not about a seek before every read."""
    seq = [op.strip() for op in ops.split(",") if op.strip()]
    reads = [i for i, op in enumerate(seq) if op == "read"]
    seeks = [i for i, op in enumerate(seq) if op.startswith("seek:")]
    if not reads or not seeks:
        return False
    return any(i < reads[-1] for i in seeks)


REGIONS = ("covered", "gap", "zeropoint", "pastend", "seek", "same", "moved", "boundary", "crossed",
           "zerostart")

# The one list of words a case name may use besides a region token or a number. Anything else is an
# unrecognised token and fails: a name that says something the runner does not know how to check is a
# name whose claim was never verified.
NAME_WORDS = ("active", "suppressed", "partition", "covers", "after", "carried",
              "answers", "none", "back", "forward", "second", "base", "mid", "top",
              "equal", "zero", "overlap", "three", "blip", "bed", "late", "track0", "track1",
              "t0", "t1", "t2", "early0", "late1", "a", "b")


def region_ok(name_token, text, arg, is_point_rule):
    """True when the case's probe actually sits in the region its name claims."""
    cues = load(text)
    lo, hi = _points(cues)
    if is_point_rule:
        pts = float(arg)
        cov = covering(cues, pts)
        if name_token == "covered":
            return bool(cov)
        if name_token == "gap":
            return (not cov) and any(c[2] <= pts for c in cues) and any(c[1] >= pts for c in cues)
        if name_token == "zeropoint":
            return any(c[1] == c[2] == pts for c in cues)
        if name_token == "pastend":
            return pts >= hi
        if name_token == "boundary":
            return _boundary(cues, pts)
        if name_token == "crossed":
            return _crossed(cues, pts)
        if name_token == "zerostart":
            return any(c[1] == pts and c[2] == pts for c in cues)
        return False
    points = read_points(arg)
    if not points:
        return False
    last = points[-1]
    if name_token == "seek":
        return seek_precedes_read(arg)
    if name_token == "same":
        return len(points) >= 2 and points[-1] == points[-2]
    if name_token == "moved":
        return len(points) >= 2 and points[-1] != points[-2]
    if name_token == "covered":
        return bool(covering(cues, last))
    if name_token == "gap":
        return (not covering(cues, last)) and any(c[2] <= last for c in cues) and any(c[1] >= last for c in cues)
    if name_token == "pastend":
        return last >= hi
    if name_token == "boundary":
        return _boundary(cues, last)
    if name_token == "crossed":
        return _crossed(cues, last)
    if name_token == "zerostart":
        return any(c[1] == last and c[2] == last for c in cues)
    return False
