"""The rule implementations this corpus checks the checker against.

Synthetic and self-contained: no product code, no parser, no dependency outside the standard
library. Each rule takes the fixture text and one input string and returns the derived value, or
None when the rule refuses the input, or KeyError when the input is not in the fixture at all. The
corpus does not ask whether these are the right reading of the subtitle formats - it asks whether
the checker derives what the manifest claims and refuses a manifest that claims something else.
"""
import re

SRT = re.compile(r"(?:^|\s)(\d{2}):([0-5]\d):([0-5]\d),(\d{3})(?=\s|$)")
VTT = re.compile(r"(?:^|\s)(?:(\d{2}):)?([0-5]\d):([0-5]\d)\.(\d{3})(?=\s|$)")


def _secs(h, m, s, ms):
    return (int(h) if h else 0) * 3600 + int(m) * 60 + int(s) + int(ms) / 1000.0


def _line(text, needle):
    for ln in text.split("\n"):
        if ln.strip() == needle.strip():
            return ln
    return None


def _block(text, needle):
    lines = text.split("\n")
    for i, ln in enumerate(lines):
        if ln.strip() == needle.strip():
            start = i
            while start > 0 and lines[start - 1].strip() != "":
                start -= 1
            end = i
            while end + 1 < len(lines) and lines[end + 1].strip() != "":
                end += 1
            return lines[start:end + 1]
    return None


def srt_timestamp(text, needle):
    ln = _line(text, needle)
    if ln is None:
        return KeyError
    m = SRT.search(ln.strip())
    return None if not m else _secs(*m.groups())


def vtt_timestamp(text, needle):
    ln = _line(text, needle)
    if ln is None:
        return KeyError
    m = VTT.search(ln.strip())
    return None if not m else _secs(*m.groups())


def srt_block_text(text, needle):
    block = _block(text, needle)
    if block is None:
        return KeyError
    return None if len(block) < 3 else "\n".join(block[2:])


def vtt_block_identifier(text, needle):
    block = _block(text, needle)
    if block is None:
        return KeyError
    if len(block) < 2:
        return None
    first = block[0].strip()
    return "" if (VTT.search(first) or "-->" in first) else first


def vtt_block_settings(text, needle):
    block = _block(text, needle)
    if block is None:
        return KeyError
    for ln in block:
        if "-->" in ln:
            parts = ln.split("-->", 1)[1].split()
            return " ".join(parts[1:]) if len(parts) > 1 else ""
    return None


RULES = {
    "srt_timestamp": srt_timestamp,
    "vtt_timestamp": vtt_timestamp,
    "srt_block_text": srt_block_text,
    "vtt_block_identifier": vtt_block_identifier,
    "vtt_block_settings": vtt_block_settings,
}
