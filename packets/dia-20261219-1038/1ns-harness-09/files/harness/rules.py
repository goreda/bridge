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


"""A stateful clock: jumps and reads, in sequence, with the emitted set carried along."""
import math

BAD_CLOCK = "BAD_CLOCK"


def run(text, ops):
    """Run a sequence of ops and return the trace.

    ops: 'jump:<t>' or 'read', separated by ';'. A read answers the cue covering the clock, and a
    cue that has already emitted in this pass answers REENTERED instead of a fresh line. A clock
    that is not finite refuses at the jump and does not move.
    """
    cues = parse(text)
    clock = 0.0
    emitted = set()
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
                    answer = body + (" REENTERED" if body in emitted else "")
                    emitted.add(body)
                    break
            trace.append("%.1f:%s" % (clock, answer))
    return " | ".join(trace) if trace else "EMPTY"


def non_finite(text, t):
    """A clock reading that is not finite is a named refusal, for every non-finite value."""
    return BAD_CLOCK if not math.isfinite(t) else "OK"


RULES = {"run": run, "non_finite": non_finite}
