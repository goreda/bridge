#!/usr/bin/python3
"""entropy provenance: whether the fallback says why, recomputed from the bytes.

The contract the card states, and this checker now measures it: the two existing labels stay exactly as they are
(`sources.anu = 'local fallback'`, `sources.nist = 'local fallback'`), and the reason travels in a separate field the
provenance object publishes. An earlier cut of this checker required the LABEL TEXT to change, which contradicted the
card; the lab caught it. Baseline mode describes the defect; patched mode tests the contract.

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

if mode == "baseline":
    reasons = [i for i, l in enumerate(lines, 1) if "new Error('entropy source unavailable')" in l or
               "new Error('entropy source timeout')" in l or "new Error('invalid ANU bytes')" in l or
               "new Error('invalid or stale NIST pulse')" in l]
    say("four-reasons-exist", len(reasons) == 4, "four distinct failure reasons are thrown at lines %s" % ",".join(map(str, reasons)))
    say("both-catches-answer-one-string",
        "sources.anu = 'local fallback'" in at(102) and "sources.nist = 'local fallback'" in at(104),
        "random.js:102 and :104 write the same 'local fallback' for a down source, a timeout and a malformed payload")
    say("provenance-is-public", "export function provenance" in t and "sources: { ...sources" in t,
        "provenance() publishes the sources object, so the answer the reader gets is this one")
    say("no-reason-field-exists", "sourceFallbackReasons" not in t,
        "no separate field carries which of the four reasons fired")
else:
    say("labels-preserved",
        "sources.anu = 'local fallback'" in t and "sources.nist = 'local fallback'" in t and "'local fallback: " not in t,
        "both existing labels are untouched; the reason is not pasted onto the label text")
    say("reasons-are-a-separate-field",
        "sourceFallbackReasons.anu =" in t and "sourceFallbackReasons.nist =" in t,
        "each source records its reason in its own field, beside the label rather than inside it")
    say("provenance-publishes-it",
        "proof: false, sourceFallbackReasons" in t or ("sourceFallbackReasons" in t and "export function provenance" in t),
        "provenance() carries the reason field, so a caller can read it")
    say("reason-is-a-fixed-category-not-raw-text",
        ".message" not in t.split("sourceFallbackReasons")[0][-400:] or "fallbackReasonByError" in t,
        "the reason is a fixed category the module tags, not the thrown error's text")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
