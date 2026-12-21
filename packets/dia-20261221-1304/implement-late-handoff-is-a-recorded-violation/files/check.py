#!/usr/bin/python3
"""gorav FrameLeaseLedger: whether a hand-off that arrives in a stage that cannot accept it is recorded.

Usage: python3 files/check.py <NativeProbe.swift> [baseline|patched]
"""
import sys
from pathlib import Path

f = Path(sys.argv[1]); mode = sys.argv[2] if len(sys.argv) > 2 else "baseline"
t = f.read_text(encoding="utf-8"); lines = t.splitlines()
res = []
def say(name, ok, detail):
    res.append(ok); print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
def at(n): return lines[n-1] if 0 < n <= len(lines) else ""
def body(sig):
    i = next((k for k, l in enumerate(lines) if sig in l), -1)
    if i < 0: return ""
    depth = 0; out = []
    for l in lines[i:]:
        out.append(l); depth += l.count("{") - l.count("}")
        if depth == 0 and len(out) > 1: break
    return "\n".join(out)

handoff = body("func handedToPresenter(")
release = body("func released(")

if mode == "baseline":
    say("handoff-ignores-a-non-allocated-stage", "if stages[k] == .allocated { stages[k] = .handedToPresenter }" in handoff and "else" not in handoff,
        "NativeProbe.swift:63-67 advances the stage when the lease is allocated and does nothing otherwise")
    say("handoff-records-no-violation", "violationCount" not in handoff,
        "the same function records no violation, so a late or repeated hand-off is dropped silently")
    say("release-records-violations", "violationCount += 1" in release,
        "the release path does record its violations, which is the shape this one is missing")
    say("violation-lists-cap-at-64", t.count("count < 64") >= 3,
        "every violation list is capped at 64 entries while the count stays exact")
else:
    say("handoff-records-a-violation", "violationCount += 1" in handoff,
        "a hand-off that cannot advance the stage counts a violation")
    say("handoff-records-the-session", "violationsBySession[session, default: 0] += 1" in handoff,
        "the violation is attributed to the session it happened in")
    say("handoff-carries-the-handle", "append(h)" in handoff,
        "the violation list carries the handle that was handed, not a literal")
    say("handoff-still-advances-from-allocated", "if stages[k] == .allocated { stages[k] = .handedToPresenter }" in handoff,
        "an allocated lease still advances to handedToPresenter")
    say("late-handoff-list-is-capped", "lateHandoffList.count < 64" in handoff,
        "the new list keeps the same 64-entry cap as the others")
    say("release-path-unchanged", "violationCount += 1" in release,
        "the release path still records its own violations")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
