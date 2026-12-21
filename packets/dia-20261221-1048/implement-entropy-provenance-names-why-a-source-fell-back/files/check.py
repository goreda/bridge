#!/usr/bin/python3
"""entropy provenance: whether the fallback says why, recomputed from the bytes.

Usage: python3 files/check.py <file> [baseline|patched]
"""
import sys
from pathlib import Path

f = Path(sys.argv[1]); mode = sys.argv[2] if len(sys.argv) > 2 else "baseline"
t = f.read_text(encoding="utf-8"); lines = t.splitlines()
res = []
def say(name, ok, detail):
    res.append(ok); print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
def at(n): return lines[n-1] if 0 < n <= len(lines) else ""

reasons = [i for i, l in enumerate(lines, 1) if "new Error('entropy source unavailable')" in l or
           "new Error('entropy source timeout')" in l or "new Error('invalid ANU bytes')" in l or
           "new Error('invalid or stale NIST pulse')" in l]
if mode == "baseline":
    say("four-reasons-exist", len(reasons) == 4, "four distinct failure reasons are thrown at lines %s" % ",".join(map(str, reasons)))
    say("both-catches-answer-one-string",
        "sources.anu = 'local fallback'" in at(102) and "sources.nist = 'local fallback'" in at(104),
        "random.js:102 and :104 write the same 'local fallback' for a down source, a timeout and a malformed payload")
    say("provenance-is-public", "export function provenance" in t and "sources: { ...sources" in t,
        "provenance() publishes the sources object, so the answer the reader gets is this one")
    say("no-reason-is-carried", "local fallback:" not in t and "anuReason" not in t,
        "no field carries which of the four reasons fired")
else:
    say("reason-is-carried", "local fallback: " in t,
        "the candidate carries the reason beside the fallback")
    say("both-sources-carry-it",
        "sources.anu = 'local fallback: " in t and "sources.nist = 'local fallback: " in t,
        "both the ANU and the NIST fallback record it")
    say("provenance-still-public", "export function provenance" in t,
        "provenance() still publishes the sources object")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
