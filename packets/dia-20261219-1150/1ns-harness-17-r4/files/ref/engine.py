"""The model under test. Its helpers are the ones a partition check would otherwise be measured with,
which is exactly why the differential run compares it against an independent reference."""


def covering(cues, pts):
    return [c for c in cues if c[1] <= pts < c[2]]


def winner_of(cs):
    return min(cs, key=lambda c: (-c[1], c[0]))


def answer(cues, pts):
    cs = covering(cues, pts)
    if not cs:
        return "NONE", "NONE"
    win = winner_of(cs)
    losers = [c for c in cs if c is not win]
    sup = "|".join(c[3] for c in sorted(losers, key=lambda c: c[0])) or "NONE"
    return win[3], sup
