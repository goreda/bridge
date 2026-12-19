"""Selection across a seek: the covering set is exactly drawn plus suppressed, and a seek does not
carry the previous answer forward.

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
    "active": active,
    "suppressed": suppressed,
    "partition": partition,
    "after": after,
    "after_suppressed": after_suppressed,
    "carried": carried,
}
POINT_RULES = {"active", "suppressed", "partition"}


def _points(cues):
    starts = [c[1] for c in cues]
    ends = [c[2] for c in cues]
    return min(starts), max(ends)


def seek_precedes_read(ops):
    """True only when a seek comes BEFORE the final read. A case that reads first and seeks after does
    not measure a seek at all, and must not be allowed to say it does."""
    seq = [op.strip() for op in ops.split(",") if op.strip()]
    reads = [i for i, op in enumerate(seq) if op == "read"]
    seeks = [i for i, op in enumerate(seq) if op.startswith("seek:")]
    if not reads or not seeks:
        return False
    return any(i < reads[-1] for i in seeks)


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
    return False


REGIONS = ("covered", "gap", "zeropoint", "pastend", "seek", "same", "moved")
