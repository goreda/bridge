# 1ns-265 PROP-chapter: the current chapter as a typed reading over the module's own table

Product work from bridge rounds 277-280, packets/dia-20261211-1352/1ns-265.
Row milestone M1. Base pin gorav 1351be55. Two changes and nothing else, as
the card orders: one case added to ChapterNavigationRefusal, one new file
ChapterReading.swift. The packet's SYMBOL-ABSENCE.txt zero-hit greps
(currentChapter, ChapterReading, positionOutsideTable over 119 files)
re-verified here over the 146-file closure at 1351be55, snapshot d99339ca:
0 hits. No held Photon/Grain file was read or used.

## The ChapterNavigation.swift change (verified, not asserted)

Base export carried as base-ChapterNavigation.swift, sha256
cca7eafbe8bfae8bf5b87b4e0d751f963c65b77ca487f4390c4fe31452c1614a, verified
byte-identical to BOTH the packet copy and the closure's own file at
1351be55. The returned ChapterNavigation.swift (sha256 14008df33cafdb0fc6725e8bdb26de0eaf2c5f9eb88958b370d65bcf68feddb5) differs from
that base by exactly one line: case positionOutsideTable(position: Double)
added to ChapterNavigationRefusal after boundary. diff base vs returned: one
addition, zero removals; target keeps its behaviour and its cases, nothing
else moves.

## What the product adds (new file ChapterReading.swift)

- ChapterReading: exactly two cases, .unavailable and
  .current(ChapterNavigationEntry), carrying the module's own entry; no
  second chapter type.
- currentChapter(entries:position:): empty entries ->
  .success(.unavailable) (no chapter table is a fact, not a failure, and not
  chapter 0); nil, non-finite or negative position -> .unknownPosition
  (exactly the rule target already applies); the table validated with the
  same inventory rules target uses (non-negative indices, no duplicates,
  finite starts and ends, endSeconds >= startSeconds, strictly increasing
  starts, millisecond conversion Int64(exactly:) accepts) ->
  .invalidInventory on any failure; position before the first entry's start
  or past the last entry's end -> .positionOutsideTable(position:) carrying
  the position as passed, refused never clamped (a clamped index reports a
  chapter the position is not in); otherwise the last entry whose
  startSeconds <= position, a boundary position belonging to the chapter
  that starts there.
- All twelve check expectations reproduced with an independent
  reimplementation, including S6 (30s on a boundary reads chapter 1), S8/S9
  (the two out-of-table refusals on the late table), S10/S11 (non-monotonic
  and duplicate-index inventories) and S12 (zero inside a table that starts
  at zero).
- No player coupling, no observation registration, no shell code;
  publishing the reading at the session's position point is out of scope
  and is not claimed.

## Files

- ChapterNavigation.swift       14008df33cafdb0fc6725e8bdb26de0eaf2c5f9eb88958b370d65bcf68feddb5  (one case added to the base export)
- ChapterReading.swift          49ca129c01d93c9e5ce56c9dd7f251715f7e83da14f7286490063e36e314e5a2  (product, new)
- CHAPTER-tests.swift           e9928e1842e23ae47034385756d143347396fe21bd104cc9c4a229a188d4cbe2  (runner, the packet's own file carried fully verbatim, @main included)
- base-ChapterNavigation.swift  cca7eafbe8bfae8bf5b87b4e0d751f963c65b77ca487f4390c4fe31452c1614a  (base export)

## Tests

The packet's own counting runner (enum CHAPTERRunner, template shape, @main
struct Main already included in the packet) is carried byte for byte. 12
top-level check statements (S1-S12), no loop, so the run must print
ALL_CHECKS_PASS n=12; a zero-check green exits 1 by the runner's own guard.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with ChapterReading.swift sha256 49ca129c01d93c9e5ce56c9dd7f251715f7e83da14f7286490063e36e314e5a2 and the one-case-added
# ChapterNavigation.swift inside the module glob, against the 146-file
# dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       CHAPTER-tests.swift -o .build/265-tests
LD_LIBRARY_PATH=.build ./.build/265-tests
```

Expected: ALL_CHECKS_PASS n=12, exit 0. The count 12 is derived from the
file before any run and is not adjusted after; it is the predicted count,
kept separate from any observed run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure at 1351be55 with this
card's two changes absent: ChapterNavigation.swift exactly as the base
export (sha cca7eafb), no ChapterReading.swift.

Predicted red, stated precisely per the card: cannot find 'currentChapter'
in scope on all twelve checks, and S8 and S9 add one member-access error
naming ChapterNavigationRefusal (has no member 'positionOutsideTable'). No
other type name is predicted; if the compiler also names ChapterReading,
the prediction is wrong and the desk corrects it next round.

## gor call-site and registration

gor call-site NOT_RUN on macOS, as the card marks it; not faked. Publishing
the reading at the session's position point is out of scope per the card and
is not claimed; flagged, not invented.

## LEDGER row line (row PROP-chapter)

PROP-chapter: counted run used product sha256 49ca129c01d93c9e5ce56c9dd7f251715f7e83da14f7286490063e36e314e5a2 (plus the verified
one-case ChapterNavigation.swift add), run count n=12 (predicted from the
file before any run; NOT_RUN here, the ops run confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-265 since 2026-12-11 10:58 UTC.
