#!/usr/bin/python3
"""gorav FrameCadence: whether the FRAME-WORK line's n= counts the work samples it summarises.

Rule 173 note: the surface is the printed n= in the FRAME-WORK line, which needs a Swift run the desk host does not
have. These checks are structural and are labelled text arms in the SPEC; the lab's run must read the printed line.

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

linesfn = body("public func lines(now:")
work = linesfn[linesfn.find("workLine = String"):] if "workLine = String" in linesfn else ""
interval = linesfn[linesfn.find("intervalLine = String"):linesfn.find("workLine = String")] if "workLine = String" in linesfn else ""

if mode == "baseline":
    say("count-is-the-interval-count", "public var count: Int { intervalSamples.count + (firstCompleted == nil ? 0 : 1) }" in t,
        "FrameCadence.swift:86 defines count as the interval sample count")
    say("work-line-prints-that-count", "age, count, cadenceMs" in work,
        "the FRAME-WORK line prints n= that same interval count")
    say("the-sets-are-different-lengths", "workSamples.append(work)" in body("public mutating func note(") and "intervalSamples.append(dt)" in body("public mutating func note("),
        "work and interval samples are collected separately, so the two counts are not the same number")
    say("the-gate-parses-the-line", "frame_cadence_gate.py" in t,
        "the line is parsed by the gate, so its n= is read as the sample count it claims to be")
else:
    say("work-line-prints-its-own-count", "age, workSamples.count, cadenceMs" in work,
        "the FRAME-WORK line counts the work samples it summarises")
    say("interval-line-keeps-its-own-count", "age, count, cadenceMs" in interval,
        "the FRAME-INTERVAL line still counts the interval samples")
    say("format-otherwise-unchanged", "FRAME-WORK p95=%.3fc max=%.3fc max_block=%.3ff" in work and "win=%.1fs n=%d cadence_ms=%.3f" in work,
        "the rest of the line is byte for byte what the gate parses")
    say("count-property-unchanged", "public var count: Int {" in t,
        "the published count property is untouched")
    say("the-two-lines-keep-their-own-counts-outside-the-expiry-body",
        "age, workSamples.count, cadenceMs" in work and "age, count, cadenceMs" in interval,
        "the two printed lines keep their own counts; the expiry body is outside this card's region and is not "
        "claimed here")
    say("p95-unchanged", "return sorted[min(max(rank, 1), sorted.count) - 1]" in t,
        "the percentile helper is untouched")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
