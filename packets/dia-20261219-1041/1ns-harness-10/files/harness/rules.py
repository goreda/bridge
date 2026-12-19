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


"""An invalid jump inside a sequence: the clock must not move and the published set must not change."""
import math

BAD_CLOCK = "BAD_CLOCK"


def run(text, ops):
    """Run a jump/read sequence. An invalid jump refuses, and changes nothing.

    A jump whose value is not a finite time appends BAD_CLOCK to the trace, leaves the clock where it
    was, and leaves the published set alone - so the next read answers at the retained clock, and
    answers REENTERED because that cue had already published.
    """
    cues = parse(text)
    clock = 0.0
    published = set()
    trace = []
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
                    published.add(body)
                    break
            trace.append("%.1f:%s" % (clock, answer))
    return " | ".join(trace) if trace else "EMPTY"


def refusals(text, ops):
    """How many refusals the sequence carries: one per invalid jump, and nothing else."""
    return run(text, ops).split(" | ").count(BAD_CLOCK)


RULES = {"run": run, "refusals": refusals}
