"""Cue timing rules against a clock the harness controls.

Synthetic and self-contained: no product code, no parser, no dependency outside the standard
library. A timeline is a list of cues (start, end, text) in seconds. The rules answer one question
each about a cue list and a clock reading, and a rule that refuses returns None.
"""
import re

CUE = re.compile(r"^(\d{2}):(\d{2}):(\d{2}),(\d{3})\s*-->\s*(\d{2}):(\d{2}):(\d{2}),(\d{3})$")


def _secs(h, m, s, ms):
    return int(h) * 3600 + int(m) * 60 + int(s) + int(ms) / 1000.0


def parse(text):
    """Cues as [(start, end, text)], in file order."""
    cues = []
    block = []
    for ln in text.split("\n") + [""]:
        if ln.strip():
            block.append(ln)
            continue
        if len(block) >= 2:
            m = CUE.match(block[1].strip())
            if m:
                g = m.groups()
                cues.append((_secs(*g[:4]), _secs(*g[4:]), "\n".join(block[2:])))
        block = []
    return cues


def cue_active(text, t):
    """The text of the cue that covers t. Start is inclusive, end is exclusive."""
    for start, end, body in parse(text):
        if start <= t < end:
            return body
    return None


def cue_gap(text, t):
    """True when no cue covers t - the clock is inside a gap, not inside a cue."""
    return None if cue_active(text, t) is not None else True


def cue_overlap(text, t):
    """How many cues cover t at once."""
    return sum(1 for start, end, _ in parse(text) if start <= t < end)


def clock_jump(text, t):
    """The cue at t after a backward jump: reported as JUMP_BACKWARD, never as a cue."""
    cues = parse(text)
    if not cues:
        return None
    if t < max(start for start, _, _ in cues):
        return "JUMP_BACKWARD"
    return cue_active(text, t)


RULES = {
    "cue_active": cue_active,
    "cue_gap": cue_gap,
    "cue_overlap": cue_overlap,
    "clock_jump": clock_jump,
}
