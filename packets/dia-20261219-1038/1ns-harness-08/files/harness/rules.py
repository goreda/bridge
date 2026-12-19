"""Synthetic cue timeline helpers. No product code, standard library only."""
import re

CUE = re.compile(r"^(\d{2}):(\d{2}):(\d{2}),(\d{3})\s*-->\s*(\d{2}):(\d{2}):(\d{2}),(\d{3})$")


def secs(h, m, s, ms):
    return int(h) * 3600 + int(m) * 60 + int(s) + int(ms) / 1000.0


def parse(text):
    cues, block = [], []
    for ln in text.split("\n") + [""]:
        if ln.strip():
            block.append(ln)
            continue
        if len(block) >= 2:
            m = CUE.match(block[1].strip())
            if m:
                g = m.groups()
                cues.append((secs(*g[:4]), secs(*g[4:]), "\n".join(block[2:])))
        block = []
    return cues


"""Boundary contact: what happens exactly where two cues meet."""


def at(text, t):
    """Cue texts covering t. An end is exclusive and a start is inclusive, so a shared boundary
    belongs to the later cue and to exactly one cue."""
    return "|".join(body for start, end, body in parse(text) if start <= t < end) or "NONE"


def zero_length(text):
    """Zero-length cues are never active, and are counted so they cannot hide."""
    cues = parse(text)
    zero = [body for start, end, body in cues if end == start]
    return "%d %s" % (len(zero), "|".join(zero) if zero else "NONE")


def touching(text):
    """Adjacent cue pairs that meet exactly: an end equal to the next start."""
    cues = sorted(parse(text), key=lambda c: c[0])
    return sum(1 for i in range(len(cues) - 1) if cues[i][1] == cues[i + 1][0])


def starts_at_end(text, t=None):
    """The cue whose start is exactly the timeline's end.

    The timeline ends at the latest end in it. A cue that starts there extends nothing by itself -
    a zero-length cue at that instant is still never active - so this answers which cue sits on the
    boundary, not what a reader would print.
    """
    cues = parse(text)
    if not cues:
        return "NONE"
    end = max(e for _, e, _ in cues)
    names = [body for start, _, body in cues if start == end]
    return "|".join(names) if names else "NONE"


RULES = {"at": at, "zero_length": zero_length, "touching": touching, "starts_at_end": starts_at_end}
