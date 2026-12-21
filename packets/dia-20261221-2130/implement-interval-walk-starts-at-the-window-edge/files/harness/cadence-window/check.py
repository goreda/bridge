#!/usr/bin/python3
"""gorav FrameCadence: whether the pts window is walked on one clock.

Rule 173 note: the surface this claim names is the number the line prints (cadence_ms / the p95 ratio), which needs a
Swift run the desk host does not have. The desk's checks below are structural and are labelled text arms in the SPEC;
the runtime witness is the lab's Swift run, whose test must read lines(now:).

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

note = body("public mutating func note(")
expire = body("public mutating func expire(")
measured = body("public func measuredCadence(")
linesfn = body("public func lines(now:")

if mode == "baseline":
    say("pts-deltas-carry-no-time", "ptsDeltas.append(d)" in note and "ptsDeltas: [Double]" in t,
        "FrameCadence.swift:33 keeps bare deltas, so nothing records when one was accepted")
    say("expire-ignores-the-pts-deltas", "ptsDeltas" not in expire and "ptsSamples" not in expire,
        "the expiry never looks at the pts deltas, so nothing ties them to the window the line prints")
    say("measured-cadence-reads-the-bare-deltas", "ptsDeltas.sorted()" in measured,
        "the cadence is the median of those untimed deltas")
    say("the-line-claims-a-window", "windowAge(now: now)" in linesfn and "cadence_src=" in linesfn,
        "the line prints win= and cadence_src=pts, so it claims a window it does not measure on one clock")
else:
    say("each-delta-carries-its-completion", "ptsSamples.append((delta: d, completed: completed))" in note,
        "a delta is stored with the completion time it was accepted at")
    say("expiry-filters-on-the-completion-clock", "ptsSamples = ptsSamples.filter { $0.completed >= cutoff }" in expire,
        "the expiry drops a delta by that same completion time against the same cutoff")
    say("no-mixed-walk", "walkedPts" not in expire,
        "nothing adds source pts onto the presenter clock any more")
    say("measured-cadence-keeps-its-shape", "ptsSamples.map { $0.delta }" in measured and "minCadenceSamples" in measured,
        "the cadence is still the median of the deltas with the same sample floor")
    say("the-pts-filter-holds-on-whatever-walk-the-file-carries",
        "ptsSamples = ptsSamples.filter { $0.completed >= cutoff }" in expire,
        "this card's own rule - a delta is kept by the completion time it was accepted at - is in the file; the "
        "interval walk itself is outside this card's region and is not claimed here")
    say("note-band-unchanged", "d >= Self.minCadenceSeconds, d <= Self.maxCadenceSeconds" in note,
        "the accepted band is the one it was")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
