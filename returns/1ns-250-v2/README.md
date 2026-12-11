# 1ns-250 v2 PROP-secondary-sid: renamed to SubtitleSidecarSlotSelection per the round-215 card correction

v2 of the 1ns-250 return. The v1 return (tarball cc584476, mirrored at G1247
and verified) followed the card's original wording and named the struct
SubtitleSidecarSelection; the module already carries an enum of that name at
Sources/GorAVSubtitles/SubtitleSidecarSession.swift:7, so the file could not
compile inside its own module (ops batch returns/1ns-batch-20261211-runs.md at
708c32f: invalid redeclaration at SubtitleSidecarPlan.swift:82, ambiguous
lookup at :139). The desk's ruling is the smaller change: the card now orders
SubtitleSidecarSlotSelection, the module's enum is untouched, the tests
fragment needs no edit (it never spells the type name), and the count stays
n=7. The v1 mirror stays byte-identical as evidence; this v2 is the
corrected-card return.

What changed in v2, and nothing else: three occurrences of the struct name in
the product file (declaration, selectForSlot return type, construction), plus
the type name in the call-site diff. Product logic, runner and base are
unchanged from v1; the seven check expectations are re-verified against the
renamed semantics with an independent reimplementation, all reproduced.

Base pin unchanged: files/base-SubtitleSidecarPlan.swift is byte-identical to
snapshots/main-bytes/gorav-0c01c0c7/Sources/GorAVSubtitles/SubtitleSidecarPlan.swift,
sha256 8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846.
Row milestone M1. No held Photon/Grain file was read or used.

## Files

- SubtitleSidecarPlan.swift      2f0d38e9c78874ca83ebefc4812bf0029deb54de61b4d2a0bce46d3fa14c1f5c  (product v2, SubtitleSidecarSlotSelection)
- SECONDARY-tests.swift          25653486b78f843e954c46fa3ab45f2ba18fa73c030ab88d6ec62949bb72952e  (runner, template shape, assertions byte for byte; identical to v1)
- base-SubtitleSidecarPlan.swift 8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846  (base export)
- gor-callsite-250.diff.txt      (call-site diff with the renamed type, NOT_RUN on macOS)

## Tests

The runner follows packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift
exactly, module import GorAVSubtitles. 7 top-level check statements, none in
a loop, so the run must print ALL_CHECKS_PASS n=7.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift
# with this card's SubtitleSidecarPlan.swift sha256 2f0d38e9c78874ca83ebefc4812bf0029deb54de61b4d2a0bce46d3fa14c1f5c swapped into the glob
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       SECONDARY-tests.swift -o .build/250-tests
LD_LIBRARY_PATH=.build ./.build/250-tests
```

Per the round-213 recipe correction the glob builds the whole module (the
colliding enum lives in SubtitleSidecarSession.swift, which is exactly the
file that made v1 red), with the card's file inside it. Expected:
ALL_CHECKS_PASS n=7, exit 0 (derived from the file before any run and not
adjusted after).

## Base run (NOT_RUN here, same prerequisite)

Same test file, module built from base-SubtitleSidecarPlan.swift sha256
8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846 inside the
full module glob.

Predicted red: the base has no selectForSlot and no SubtitleSidecarSlotSelection,
so the test does not compile; the red names type 'SubtitleSidecarPlan' has no
member 'selectForSlot' at the S1 check. Stated per the base-run rule: base:
does not compile, selectForSlot/SubtitleSidecarSlotSelection absent from
base-SubtitleSidecarPlan.swift sha256 8f387a6b.

## Call-site diff caveat

gor-callsite-250.diff.txt is against the LATEST gor snapshot with line numbers
snapshot-stated, not desk-verified; per bridge round 187 the Sources/gor
paths need ops verification against the delivery tree before they count as
real call sites. The accessor names in the diff are proposals because the
module is an unwired support seam today.

## LEDGER row line (row PROP-secondary-sid)

PROP-secondary-sid: counted run used product sha256 2f0d38e9c78874ca83ebefc4812bf0029deb54de61b4d2a0bce46d3fa14c1f5c, run count n=7
(predicted from the file before any run; NOT_RUN here, the ops run confirms
the observed count). Supersedes the v1 product sha in the v1 README.

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-250 v2 since 2026-12-11 01:21 UTC.
