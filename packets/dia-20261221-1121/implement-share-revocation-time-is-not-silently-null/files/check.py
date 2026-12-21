#!/usr/bin/python3
"""share revocation: whether a 410 that could not be read says so, recomputed from the bytes.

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
    say("410-body-read-is-swallowed", "await r.json().catch(() => null)" in at(209),
        "share.js:209 turns an unreadable 410 body into null, the same value as a body that carries no time")
    say("both-states-answer-null", "typeof b?.revokedAt === 'string' ? b.revokedAt : null" in at(210),
        "share.js:210 answers null for a missing field and for a body that could not be parsed")
    say("no-state-is-reported", "revokedAtUnreadable" not in t and "revokedBody" not in t,
        "no field in the thrown error distinguishes the two")
else:
    say("readable-time-still-carried", "b.revokedAt" in t,
        "a 410 that carries a time still carries it")
    say("unreadable-body-is-its-own-answer", "revokedAtUnreadable" in t,
        "an unreadable body has its own field rather than sharing null with an absent one")
    say("absent-time-still-null", "revokedAt: null" in t or "revokedAt === null" in t or "? b.revokedAt : null" in t,
        "a 410 with no time still reads null, as today")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
