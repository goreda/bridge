# 1ns-250 PROP-secondary-sid: the secondary sidecar selection as its own reading

Product work from bridge rounds 181-182 (297f1de4), packets/dia-20261211-0230/1ns-250,
assigned at bridge 3632d318. Base pin verified against the snapshot:
files/base-SubtitleSidecarPlan.swift is byte-identical to
snapshots/main-bytes/gorav-0c01c0c7/Sources/GorAVSubtitles/SubtitleSidecarPlan.swift,
sha256 8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846
(FILES.tsv: 9518 bytes, git blob sha1 b61f306ff361f9e268d51d322a4fc812def1692d).
Row milestone M1. No held Photon/Grain file was read or used.

## What the product adds (SubtitleSidecarPlan.swift, everything else untouched)

- SubtitleSidecarSelection (slot, candidate, selector): the reading that says
  which slot a pick belongs to, so a secondary read can never be mistaken for
  a primary one.
- selectForSlot(_:_:from:): resolves through the existing select(_:from:) so
  the primary and secondary paths cannot disagree; no new refusal cases (the
  existing set is the whole vocabulary). An empty set refuses .noSidecars and
  an ASS-only set refuses .unsupportedASS exactly as select does; no silent
  primary fallback. The file's own header contract stands: no file I/O, no
  discovery. The product logic was verified against all seven check
  expectations with an independent reimplementation; every expectation
  reproduced.

## Files

- SubtitleSidecarPlan.swift      b5487b9acc9394a740cbe1505ee49fecb5a934f63c529e92ca1cd132d51b0fcb  (product)
- SECONDARY-tests.swift          25653486b78f843e954c46fa3ab45f2ba18fa73c030ab88d6ec62949bb72952e  (runner, template shape, assertions byte for byte)
- base-SubtitleSidecarPlan.swift 8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846  (base export)
- gor-callsite-250.diff.txt      (the secondary-sid read reaching the typed reading, NOT_RUN on macOS)

## Tests

The runner follows packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift
exactly (enum runner, counting check, assertions unchanged, ALL_CHECKS_PASS
n=<passed>, ALL_CHECKS_PASS n=0 with exit 1 on a zero-check green, FAILURES=n
with exit 1), with the module import adapted to GorAVSubtitles. 7 top-level
check statements, none in a loop, so the run must print ALL_CHECKS_PASS n=7.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so SubtitleSidecarPlan.swift
# module glob: SubtitleSidecarPlan.swift sha256 b5487b9acc9394a740cbe1505ee49fecb5a934f63c529e92ca1cd132d51b0fcb
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       SECONDARY-tests.swift -o .build/250-tests
LD_LIBRARY_PATH=.build ./.build/250-tests
```

Expected: ALL_CHECKS_PASS n=7, exit 0 (7 top-level check statements, none in
a loop; derived from the file before any run and not adjusted after).

## Base run (NOT_RUN here, same prerequisite)

Same test file, module built from base-SubtitleSidecarPlan.swift sha256
8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846.

Predicted red: the base has no SubtitleSidecarSelection and no selectForSlot,
so the test does not compile; the red names
type 'SubtitleSidecarPlan' has no member 'selectForSlot' at the S1 check.
Stated per the base-run rule: base: does not compile,
selectForSlot/SubtitleSidecarSelection absent from base-SubtitleSidecarPlan.swift
sha256 8f387a6b.

## Call-site diff caveat

gor-callsite-250.diff.txt is against the LATEST gor snapshot with line numbers
snapshot-stated, not desk-verified. Per bridge round 187, ops found
Sources/gor/Engine/ absent from the delivery tree; this diff touches
Sources/gor/Player/PPController.swift and needs the same ops verification
before it counts as a real call site. The accessor names in the diff are
proposals because the module is an unwired support seam today.

## LEDGER row line (row PROP-secondary-sid)

PROP-secondary-sid: counted run used product sha256 b5487b9acc9394a740cbe1505ee49fecb5a934f63c529e92ca1cd132d51b0fcb, run count n=7
(predicted from the file before any run; NOT_RUN here, the ops run confirms
the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-250 since 2026-12-10 23:09 UTC.
