#!/usr/bin/env python3
"""The named-measurement stamp, in every ISO 8601 form the table may carry.

2026-12-30 (main): the resolver refused `peer record 2026-12-30T23:30 ...`. The cause was not the `T`: `DATE` was
`\\b\\d{4}-\\d{2}-\\d{2}\\b`, and `\\b` fails between `30` and `T` because both are word characters, so the day never
matched and the clock inside `T23:30` never matched either - a valid citation read as prose. The fix was the family,
not the case: one `STAMP` token covering `T` or space, optional seconds, optional fraction, and `Z`, `+03:00` or
`+0300`, with `DATE` and `CLOCK` bounded by lookarounds instead of word boundaries.

This test is the reason the fix cannot rot back into a special case: every form below is a string the table may
legitimately carry, and the two refusals are the ones the position rule exists for - a keyword that points straight
at a path is a cloak, and a keyword with no stamp is prose wearing a keyword.

checks: the accepted stamps (T, space, seconds, fraction, Z, offset with and without a colon, date only, clock only,
the whole-cell peer form with an ordinal); the refusals (keyword then path, keyword then prose, empty); and that a
path AFTER the stamp is still accepted, because in these cells a path is the evidence.
"""
import importlib.util
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("verdict_source", HERE / "verdict_source.py")
V = importlib.util.module_from_spec(spec)
spec.loader.exec_module(V)

SOURCES = [V.PEER_SOURCE, V.NAMED_MEASUREMENT, V.PRIVATE_SRC]
fails = 0


def check(name, ok, out=""):
    global fails
    print(("OK %s" % name) if ok else ("FAIL %s: %s" % (name, out)))
    if not ok:
        fails += 1


ACCEPTED = [
    ("T separator", "peer record 2026-12-30T23:30 the lab's own run"),
    ("space separator", "peer record 2026-12-30 23:30 the lab's own run"),
    ("seconds", "peer record 2026-12-30T23:30:45 the lab's own run"),
    ("fraction", "peer record 2026-12-30T23:30:45.123 the lab's own run"),
    ("Z", "peer record 2026-12-30T23:30:45Z the lab's own run"),
    ("offset with a colon", "peer record 2026-12-30T23:30:45+03:00 the lab's own run"),
    ("offset without a colon", "peer record 2026-12-30T23:30:45+0300 the lab's own run"),
    ("date only", "measured 2026-12-30 the desk's run"),
    ("clock only", "desk run 23:30 the lab's own run"),
    ("the whole-cell peer form with an ordinal", "peer record 2026-12-30T23:30 #1"),
    ("a path after the stamp is evidence, not a cloak",
     "witnessed by 2026-12-30T23:30 the lane's read, tools/check-no-product-source.py:12 names the mechanism"),
    ("the cell this test was written for",
     "peer record 2026-12-30 23:30 the lab's own run on the narrow packet at the pinned base, on the lab's machine "
     "(x86_64 Linux, Swift 6.0.3, offline debug build): L1-L5 pass, 37 PASS 0 FAIL exit 0"),
]

REFUSED = [
    ("a keyword pointing straight at a path", "witnessed by tools/check-verdict-source.py:12 names it"),
    ("a keyword and prose with no stamp", "peer record the lab's own run"),
    ("empty", ""),
]


def resolves(src):
    ok, _why, _line = V.resolve(src, "in2-187", HERE.parent, SOURCES)
    return ok


for name, src in ACCEPTED:
    check("accepted: " + name, resolves(src), repr(src[:60]))
for name, src in REFUSED:
    check("refused: " + name, not resolves(src), repr(src[:60]))

print("VERDICT_SOURCE_STAMPS_%s checks=%d fails=%d" % ("OK" if not fails else "FAIL", len(ACCEPTED) + len(REFUSED), fails))
sys.exit(1 if fails else 0)
