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


"""An invalid jump inside a sequence, with the whole published set compared, not one trace."""
import math

BAD_CLOCK = "BAD_CLOCK"


def _run(text, ops):
    cues = parse(text)
    clock, published, trace = 0.0, [], []
    for op in ops.split(";"):
        op = op.strip()
        if op.startswith("jump:"):
            raw = op.split(":", 1)[1]
            try:
                t = float(raw)
            except ValueError:
                trace.append(BAD_CLOCK)
                continue
            if not math.isfinite(t):
                trace.append(BAD_CLOCK)
                continue
            clock = t
            continue
        if op == "read":
            answer = "NONE"
            for start, end, body in cues:
                if start <= clock < end:
                    answer = body + (" REENTERED" if body in published else "")
                    if body not in published:
                        published.append(body)
                    break
            trace.append("%.1f:%s" % (clock, answer))
    return " | ".join(trace) if trace else "EMPTY", published


def run(text, ops):
    """The trace. A refusal never moves the clock and never touches the published set."""
    return _run(text, ops)[0]


def set_around(text, ops):
    """The whole published set before and after the invalid jump, compared as a set.

    A single repeated trace line can be true while the set behind it changed. This compares the
    entire set: every cue that had published before the refusal against every cue published after.
    """
    head, tail = ops.split("|", 1)
    before = _run(text, head)[1]
    after = _run(text, head + ";" + tail)[1]
    same = sorted(before) == sorted(after)
    return "before=%s after=%s %s" % (
        ",".join(before) or "none", ",".join(after) or "none", "UNCHANGED" if same else "CHANGED")


def refusals(text, ops):
    return run(text, ops).split(" | ").count(BAD_CLOCK)


RULES = {"run": run, "set_around": set_around, "refusals": refusals}
