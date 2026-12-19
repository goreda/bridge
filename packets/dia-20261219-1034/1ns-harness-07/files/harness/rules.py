"""Synthetic timeline helpers. No product code, standard library only."""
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


SKIPPED = "SKIPPED"
REENTERED = "REENTERED"
BAD_CLOCK = "BAD_CLOCK"


def skipped(text, t):
    """Cue texts whose whole interval ended before t, in order: a forward jump skips them."""
    if t != t:
        return BAD_CLOCK
    return "|".join(body for start, end, body in parse(text) if end <= t) or "NONE"


def reentered(text, t):
    """The cue covering t after a backward jump: reported once, as REENTERED."""
    if t != t:
        return BAD_CLOCK
    cues = parse(text)
    if not cues:
        return "NONE"
    if t < min(start for start, _, _ in cues):
        return "BEFORE_FIRST"
    for start, end, body in cues:
        if start <= t < end:
            return body + " " + REENTERED
    return "NONE"


def emits_once(text, t):
    """How many cues have emitted by t: each cue emits at most once in a pass."""
    if t != t:
        return BAD_CLOCK
    return sum(1 for start, end, _ in parse(text) if start <= t)


def bad_clock(text, t):
    """A jump to a time that is not a time is a named refusal."""
    return BAD_CLOCK if t != t else "OK"


RULES = {"skipped": skipped, "reentered": reentered, "emits_once": emits_once, "bad_clock": bad_clock}
