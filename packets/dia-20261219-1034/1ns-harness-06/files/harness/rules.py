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


ORDER_FIXED = "ORDER_FIXED"
DUP_DROPPED = "DUP_DROPPED"
OVERLAP = "OVERLAP"


def ordered(text, _=0.0):
    """Cue texts in start order. An out-of-order timeline is sorted, and says so."""
    cues = parse(text)
    texts = [c[2] for c in sorted(cues, key=lambda c: (c[0], c[1]))]
    out = "|".join(texts)
    return out + " " + (ORDER_FIXED if [c[0] for c in cues] != sorted(c[0] for c in cues) else "IN_ORDER")


def deduped(text, _=0.0):
    """Identical cues collapse to one, and the count of dropped duplicates is named."""
    cues = parse(text)
    seen, out, dropped = set(), [], 0
    for start, end, body in cues:
        if (start, end, body) in seen:
            dropped += 1
            continue
        seen.add((start, end, body))
        out.append(body)
    return "|".join(out) + (" " + DUP_DROPPED + " " + str(dropped) if dropped else "")


def tie_order(text, _=0.0):
    """Cues that start together are ordered by end: the earlier end comes first."""
    cues = [c for c in parse(text)]
    starts = [c[0] for c in cues]
    if len(set(starts)) != len(starts):
        return "|".join(c[2] for c in sorted(cues, key=lambda c: (c[0], c[1])))
    return "NO_TIE"


def overlap_flag(text, _=0.0):
    """True when any two cues overlap in time."""
    cues = sorted(parse(text), key=lambda c: c[0])
    return any(cues[i][1] > cues[i + 1][0] for i in range(len(cues) - 1))


RULES = {"ordered": ordered, "deduped": deduped, "tie_order": tie_order, "overlap_flag": overlap_flag}
