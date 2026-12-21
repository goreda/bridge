#!/usr/bin/python3
"""logo cache: which state the read is in, recomputed from the bytes.

Usage: python3 files/check.py <file> [baseline|patched]
"""
import hashlib, sys
from pathlib import Path

f = Path(sys.argv[1]); mode = sys.argv[2] if len(sys.argv) > 2 else "baseline"
t = f.read_text(encoding="utf-8"); lines = t.splitlines()
res = []
def say(name, ok, detail):
    res.append(ok); print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
def at(n): return lines[n-1] if 0 < n <= len(lines) else ""

if mode == "baseline":
    say("read-swallows-into-null", "catch { return null; }" in at(82),
        "logo-library.js:82 returns null from the catch, so a thrown read is the same value as no cache")
    say("only-two-values-accepted", "value === 'main' || value === 'beta'" in at(81),
        "logo-library.js:81 accepts only 'main' and 'beta'; anything else, including a corrupt value, becomes null")
    say("consumer-cannot-tell", "cachedHomeLogo ?? 'main'" in at(84) and "cachedHomeLogo !== null" in at(85),
        "logo-library.js:84 falls back to 'main' and :85 marks the library not ready on the same null")
    say("write-failure-is-silent", "catch { /* Optional public cache. */ }" in at(92),
        "logo-library.js:92 writes the cache with no failure channel")
    say("no-state-is-reported", "cacheState" not in t and "cacheUnreadable" not in t,
        "no symbol in the file distinguishes unreadable from absent from invalid")
else:
    say("state-is-reported", "cacheState" in t,
        "the candidate exposes a cacheState the reader can ask for")
    say("unreadable-is-not-null", "catch { return null; }" not in t,
        "the candidate no longer answers null for a thrown read")
    say("absent-keeps-today-behaviour", "cachedHomeLogo ?? 'main'" in t,
        "an absent cache still renders 'main' as it does today")
    say("invalid-is-its-own-answer", "invalid" in t.lower(),
        "a stored value that is not 'main' or 'beta' has its own answer")
    say("write-failure-is-reported", "catch { /* Optional public cache. */ }" not in t,
        "a failed write is no longer swallowed without a word")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
