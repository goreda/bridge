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


"""De-duplication identity: which cue survives, in what order, keyed on what."""

IDENTITY = "PARSED_TRIPLE"


def identity(_text=None):
    """The identity this pipeline intends: the parsed (start, end, body) triple.

    Not the cue's index in the file, not its raw bytes. Two cues that parse to the same triple are
    the same cue whatever number they carry and whatever spacing their timestamp line used.
    """
    return IDENTITY


def dedupe(text):
    """Survivors in file order; the first occurrence of a triple survives, later ones drop."""
    seen, kept, dropped = set(), [], 0
    for cue in parse(text):
        if cue in seen:
            dropped += 1
            continue
        seen.add(cue)
        kept.append(cue)
    return "kept=%s dropped=%d" % ("|".join(b for _, _, b in kept), dropped)


def survivor_order(text):
    """Whether the surviving order is the file order or the time order."""
    cues = parse(text)
    seen, kept = set(), []
    for cue in cues:
        if cue in seen:
            continue
        seen.add(cue)
        kept.append(cue)
    file_order = [c[2] for c in kept]
    time_order = [c[2] for c in sorted(kept, key=lambda c: (c[0], c[1]))]
    return "FILE_ORDER" if file_order == time_order else "DIFFERS file=%s time=%s" % (
        "|".join(file_order), "|".join(time_order))


def raw_identity(text):
    """How many cues a raw-bytes identity would drop, for comparison with the parsed one."""
    raw, dropped = set(), 0
    for start, end, body in parse(text):
        line = "%.3f|%.3f|%s" % (start, end, body)
        if line in raw:
            dropped += 1
        raw.add(line)
    return str(dropped)


RULES = {"identity": identity, "dedupe": dedupe, "survivor_order": survivor_order,
         "raw_identity": raw_identity}
