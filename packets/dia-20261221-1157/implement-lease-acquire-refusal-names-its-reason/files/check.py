#!/usr/bin/python3
"""gorav LeaseTable: whether a failed acquire can say which refusal it was, with the Bool API kept.

Usage: python3 files/check.py <LeaseTable.swift> [baseline|patched]
"""
import re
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

acq = body("func acquire(handle: UInt64, bytes: Int, owner: Owner) -> Bool")
rel = body("func release(handle: UInt64) -> Bool")
tr = body("func transfer(handle: UInt64, to owner: Owner) -> Bool")
checked = body("func acquireChecked(")

if mode == "baseline":
    say("three-refusals-one-false", acq.count("return false") >= 3,
        "LeaseTable.swift:37, :38 and :41 all answer false: a negative count, a duplicate handle and a byte-counter overflow read alike")
    say("no-refusal-type", "LeaseAcquireRefusal" not in t,
        "no type in the file names a reason for a refused acquire")
    say("no-result-answer", "Result<" not in t,
        "no acquire path carries a typed answer")
    say("release-and-transfer-are-bare", "guard var e = entries[handle] else { return false }" in tr and "guard let e = entries.removeValue(forKey: handle) else { return false }" in rel,
        "LeaseTable.swift:50 and :58 answer the same bare false for an unknown handle")
else:
    say("refusal-is-typed", "enum LeaseAcquireRefusal" in t and "case negativeBytes(" in t and "case duplicateHandle(" in t and "case byteCounterOverflow(" in t,
        "the candidate names the three refusals as one type")
    say("refusal-carries-the-handle", "case negativeBytes(handle: UInt64" in t and "case duplicateHandle(handle: UInt64)" in t and "case byteCounterOverflow(handle: UInt64" in t,
        "every refusal carries the handle it refused")
    say("negative-bytes-is-its-own-case", "guard bytes >= 0 else { return .failure(.negativeBytes(" in checked,
        "a negative byte count answers its own case")
    say("duplicate-handle-is-its-own-case", "guard entries[handle] == nil else { return .failure(.duplicateHandle(" in checked,
        "a duplicate handle answers its own case")
    say("overflow-is-its-own-case", "if overflow { entries.removeValue(forKey: handle); return .failure(.byteCounterOverflow(" in checked,
        "an overflow answers its own case and still drops the entry it just made")
    # The payload checks speak only about a refusal call that exists: when a case is missing, its own case check owns that
    # failure and these stay quiet, so an arm that moves a case name falls on one check and an arm that moves a value on one.
    def args_of(call):
        m = re.search(r"\." + call + r"\(([^)]*)\)", checked)
        return None if m is None else m.group(1)
    neg_args = args_of("negativeBytes"); dup_args = args_of("duplicateHandle"); ovf_args = args_of("byteCounterOverflow")
    say("negative-bytes-carries-its-arguments", neg_args is None or ("handle: handle" in neg_args and "bytes: bytes" in neg_args),
        "when the negative-bytes refusal is used, it carries the handle it refused and the byte count it was given, not a literal")
    say("duplicate-handle-carries-its-argument", dup_args is None or "handle: handle" in dup_args,
        "when the duplicate-handle refusal is used, it carries the handle it refused, not a literal")
    say("overflow-carries-its-arguments", ovf_args is None or ("handle: handle" in ovf_args and "bytes: bytes" in ovf_args),
        "when the overflow refusal is used, it carries the handle and the byte count, not literals")
    say("bool-api-kept", "public func acquire(handle: UInt64, bytes: Int, owner: Owner) -> Bool" in t,
        "the shipped Bool acquire is still there for the callers that ship today")
    say("success-path-unchanged", "outstandingBytes = sum" in checked and "maxOutstandingBytesStore = max(maxOutstandingBytesStore, outstandingBytes)" in checked,
        "a successful acquire still counts the bytes and still moves the high-water mark")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
