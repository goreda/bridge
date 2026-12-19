"""The corpus: timelines as plain rows, and a deterministic probe grid. No product data."""


def rows(*cues):
    """cues as (track, start, end, text)."""
    return [tuple(c) for c in cues]


TIMELINES = {
    "overlap": rows((0, 1.0, 4.0, "early"), (0, 3.0, 6.0, "late")),
    "crossed": rows((0, 1.0, 9.0, "early0"), (1, 3.0, 9.0, "late1")),
    "crossed3": rows((0, 1.0, 9.0, "t0"), (1, 4.0, 9.0, "t1"), (2, 2.0, 9.0, "t2")),
    "equal": rows((0, 2.0, 5.0, "track0"), (1, 2.0, 5.0, "track1")),
    "zero": rows((0, 2.0, 2.0, "zero"), (0, 3.0, 5.0, "after")),
    "gap": rows((0, 1.0, 2.0, "first"), (0, 5.0, 6.0, "second")),
    "boundary": rows((0, 1.0, 3.0, "a"), (0, 3.0, 5.0, "b")),
    "distractor": rows((0, 1.0, 9.0, "bed"), (1, 5.0, 5.0, "blip")),
    "latezero": rows((0, 1.0, 5.0, "bed"), (0, 6.0, 6.0, "blip")),
    # Three losers on one track whose file order, name order and start order are all different:
    # file order zulu, alpha, mike; name order alpha, mike, zulu; start order zulu (1.0), mike (2.0),
    # alpha (3.0). A rule that sorted losers by name or by start would answer differently from the rule.
    "sametrack": rows((0, 1.0, 9.0, "zulu"), (0, 3.0, 9.0, "alpha"), (0, 2.0, 9.0, "mike"),
                      (1, 5.0, 9.0, "top1")),
}


def generated(seed, count):
    """A deterministic spread of timelines built from a linear congruential generator: no randomness
    source, the same corpus on every machine. Tracks, starts and lengths vary; some cues are
    zero-length by construction."""
    out = {}
    state = seed
    for index in range(count):
        state = (1103515245 * state + 12345) % (2 ** 31)
        tracks = 1 + state % 3
        state = (1103515245 * state + 12345) % (2 ** 31)
        span = 3 + state % 6
        cues = []
        for track in range(tracks):
            state = (1103515245 * state + 12345) % (2 ** 31)
            start = float(state % 10)
            state = (1103515245 * state + 12345) % (2 ** 31)
            length = float(state % (span + 1)) - 1.0
            end = start + max(0.0, length)
            cues.append((track, start, end, "g%d_%d" % (index, track)))
        out["gen%02d" % index] = cues
    return out


def corpus():
    out = dict(TIMELINES)
    out.update(generated(20261219, 12))
    return out


def probes(timeline):
    """Every quarter-second from 0 to one second past the last end."""
    end = max(c[2] for c in timeline)
    steps = int((end + 1.0) / 0.25)
    return [0.25 * i for i in range(steps + 1)]
