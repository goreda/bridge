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


"""Cue identity when the text alone cannot tell two cues apart."""


def answer_at(text, t):
    """Which cue a read answers, identified by its start time, not by its text.

    Two cues with identical text and different times are two cues; the answer names the one whose
    interval covers the reading.
    """
    for start, end, body in parse(text):
        if start <= t < end:
            return "%s@%.1f" % (body, start)
    return "NONE"


def dedupe(text):
    """What de-duplication keys on: the whole cue (start, end, text), never the text alone."""
    cues = parse(text)
    whole, by_text = set(), set()
    for start, end, body in cues:
        whole.add((start, end, body))
        by_text.add(body)
    return "CUE_KEY dropped=%d" % (len(cues) - len(whole))


def identical_count(text):
    """How many cues are byte-identical to an earlier cue in the same timeline."""
    cues = parse(text)
    seen, dupes = set(), 0
    for cue in cues:
        if cue in seen:
            dupes += 1
        seen.add(cue)
    return str(dupes)


def order_is_stable(text):
    """Identical cues keep their file order: de-duplication does not reorder what it keeps."""
    cues = parse(text)
    kept, seen = [], set()
    for cue in cues:
        if cue not in seen:
            kept.append(cue)
        seen.add(cue)
    return "STABLE" if kept == sorted(kept, key=lambda c: (c[0], c[1])) else "REORDERED"


RULES = {"answer_at": answer_at, "dedupe": dedupe, "identical_count": identical_count,
         "order_is_stable": order_is_stable}
