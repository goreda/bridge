#!/usr/bin/python3
"""library load: whether a failed load announces itself as readiness, recomputed from the bytes.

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
    say("catch-declares-readiness", "ready = true;" in at(104),
        "logo-library.js:104 sets ready = true inside the catch, so a failed load answers 'ready'")
    say("catch-hands-back-the-stale-library", "return library;" in at(106),
        "logo-library.js:106 returns the untouched library, so a failed load is the same object as an empty success")
    say("subscribers-hear-no-failure", "for (const cb of listeners) cb(library);" in at(105),
        "logo-library.js:105 notifies subscribers with that library and nothing that names a failure")
    say("retry-is-impossible", "if (!loading) loading =" in at(98),
        "logo-library.js:98 pins the promise, so a second loadLibrary() after a failure returns the failed attempt")
    say("no-state-is-named", "loadFailure" not in t and "libraryLoadState" not in t,
        "no symbol in the file names a failed load")
else:
    start = next((i for i, l in enumerate(lines) if "export function loadLibrary" in l), -1)
    ci = next((i for i, l in enumerate(lines[start:], start) if ".catch(" in l), -1) if start >= 0 else -1
    block = "\n".join(lines[ci:ci+8]) if ci >= 0 else ""
    say("failure-is-named", "loadFailure" in t or "libraryLoadState" in t,
        "the candidate names the failed load")
    say("failure-is-not-readiness", "ready = true;" not in block,
        "the catch block no longer declares the library ready")
    say("library-is-not-replaced-on-failure", "return library;" in t,
        "the in-memory library survives a failed load")
    say("subscribers-hear-it", "loadFailure" in t and "listeners" in t,
        "subscribers are notified with the failure state")
    say("retry-is-possible", "loading = null" in t or "loading = undefined" in t,
        "the failed promise is cleared so a later load can try again")
    say("success-keeps-the-memo", "finally" not in t and ("loading = null" in block or "loading = undefined" in block),
        "only the failed attempt is cleared, inside the catch; a successful load still answers from the memo (no finally)")
    say("empty-success-still-ready", "ready = true" in t,
        "a successful load still marks the library ready")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
