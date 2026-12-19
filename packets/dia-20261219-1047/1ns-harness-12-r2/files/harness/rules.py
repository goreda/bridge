"""De-duplication identity, stated once and tested against the alternatives.

Identity here is the parsed (start, end, body) triple. Not the cue's number in the file, not the
decoded text of its block, and not its style, placement or cue settings. The corpus proves the triple is
what is used, proves the decoded-text comparison is a different thing, and shows what collapses when two cues
differ only in settings - without deciding whether that collapse is right for the product.
"""
import re

CUE = re.compile(r"^(\d{2}):(\d{2}):(\d{2})[,.](\d{3})\s*-->\s*(\d{2}):(\d{2}):(\d{2})[,.](\d{3})(.*)$")

IDENTITY = "PARSED_TRIPLE"


def secs(h, m, s, ms):
    return int(h) * 3600 + int(m) * 60 + int(s) + int(ms) / 1000.0


def blocks(text):
    """Each cue block's decoded text as the reader produced it, plus its parsed fields."""
    out, block = [], []
    for ln in text.split("\n") + [""]:
        if ln.strip():
            block.append(ln)
            continue
        for i, ln2 in enumerate(block):
            m = CUE.match(ln2)
            if m:
                g = m.groups()
                out.append({
                    "text": "\n".join(block),
                    "start": secs(*g[:4]),
                    "end": secs(*g[4:8]),
                    "settings": g[8].strip(),
                    "body": "\n".join(block[i + 1:]),
                })
                break
        block = []
    return out


def triple(c):
    return (c["start"], c["end"], c["body"])


def identity(_text=None):
    return IDENTITY


def dedupe(text):
    """Survivors in file order, keyed on the parsed triple: the first occurrence survives."""
    seen, kept, dropped = set(), [], 0
    for c in blocks(text):
        if triple(c) in seen:
            dropped += 1
            continue
        seen.add(triple(c))
        kept.append(c["body"])
    return "kept=%s dropped=%d" % ("|".join(kept), dropped)


def decoded_dedupe(text):
    """The contrast: de-duplication keyed on the cue block's decoded text, not on the parsed triple.

    Decoded block text is what the reader produced from the file - newlines normalised, whitespace as
    it arrived - not the original file bytes. This comparison is between decoded text and the parsed
    triple; it makes no claim about bytes.
    """
    seen, dropped = set(), 0
    for c in blocks(text):
        if c["text"] in seen:
            dropped += 1
        seen.add(c["text"])
    return "dropped=%d" % dropped


def survivor_order(text):
    cs = blocks(text)
    seen, kept = set(), []
    for c in cs:
        if triple(c) in seen:
            continue
        seen.add(triple(c))
        kept.append(c)
    file_order = [c["body"] for c in kept]
    time_order = [c["body"] for c in sorted(kept, key=lambda c: (c["start"], c["end"]))]
    return "FILE_ORDER" if file_order == time_order else "DIFFERS file=%s time=%s" % (
        "|".join(file_order), "|".join(time_order))


def settings_ignored(text):
    """Two cues equal in start, end and body but differing in settings collapse under this identity."""
    cs = blocks(text)
    pairs = [(a, b) for i, a in enumerate(cs) for b in cs[i + 1:] if triple(a) == triple(b)]
    if not pairs:
        return "NO_SETTINGS_PAIR"
    a, b = pairs[0]
    differ = a["settings"] != b["settings"]
    return "settings_differ=%s dropped_under_triple=%d" % ("yes" if differ else "no", len(pairs))


def settings_in_identity(text):
    """The alternative reading: would the pair still collapse if settings were part of identity?"""
    cs = blocks(text)
    keys = [(c["start"], c["end"], c["body"], c["settings"]) for c in cs]
    return "would_drop=%d" % (len(keys) - len(set(keys)))


RULES = {"identity": identity, "dedupe": dedupe, "decoded_dedupe": decoded_dedupe,
         "survivor_order": survivor_order, "settings_ignored": settings_ignored,
         "settings_in_identity": settings_in_identity}
