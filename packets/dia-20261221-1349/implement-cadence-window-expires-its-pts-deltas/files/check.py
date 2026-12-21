#!/usr/bin/python3
"""gorav FrameCadence: whether the window the line claims reaches the pts deltas the cadence is measured from.

Usage: python3 files/check.py <FrameCadence.swift> [baseline|patched]
"""
import sys
from pathlib import Path

f = Path(sys.argv[1]); mode = sys.argv[2] if len(sys.argv) > 2 else "baseline"
t = f.read_text(encoding="utf-8"); lines = t.splitlines()
res = []
def say(name, ok, detail):
    res.append(ok); print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
def body(sig):
    i = next((k for k, l in enumerate(lines) if sig in l), -1)
    if i < 0: return ""
    depth = 0; out = []
    for l in lines[i:]:
        out.append(l); depth += l.count("{") - l.count("}")
        if depth == 0 and len(out) > 1: break
    return "\n".join(out)

expire = body("public mutating func expire(")
note = body("public mutating func note(")
measured = body("public func measuredCadence(")
linesfn = body("public func lines(now:")

if mode == "baseline":
    say("expire-filters-the-intervals-only", "intervalSamples" in expire and "ptsDeltas" not in expire,
        "FrameCadence.swift:63-78 expires the interval and work samples and never the pts deltas")
    say("pts-deltas-only-ever-grow", "ptsDeltas.append(d)" in note and "ptsDeltas = " not in t,
        "the only assignment to ptsDeltas is its declaration, so the deltas are the whole session's")
    say("the-line-claims-a-window", "windowSeconds: Double = 60" in t and "windowAge(now: now)" in linesfn,
        "the line is published with win=<windowAge>, so it claims a one-minute window")
    say("measured-cadence-reads-pts-deltas", "ptsDeltas.sorted()" in measured,
        "the cadence the line publishes is the median of those deltas")
else:
    say("pts-deltas-are-expired", "ptsDeltas" in expire and "ptsDeltas = keepDeltas" in expire,
        "expire now rewrites the pts deltas instead of leaving them")
    say("expiry-keeps-the-window", "keepDeltas" in expire and "walkedPts >= cutoff" in expire,
        "the deltas inside the window are kept, so the cadence is not lost")
    say("expiry-keeps-the-values", "keepDeltas.append(d)" in expire,
        "the kept list carries the original delta, not a literal")
    say("interval-path-unchanged", "intervalSamples = keepIntervals" in expire,
        "the interval samples are still filtered the way they were")
    say("measured-cadence-unchanged", "ptsDeltas.sorted()" in measured and "minCadenceSamples" in measured,
        "the cadence is still the median of the deltas, with the same sample floor")
    say("note-path-unchanged", "ptsDeltas.append(d)" in note,
        "note still records the delta the same way")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
