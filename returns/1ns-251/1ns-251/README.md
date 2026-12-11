# 1ns-251 LAUNCH-volume: the launch volume request as a typed reading

Product work from bridge rounds 181-182 (297f1de4), packets/dia-20261211-0230/1ns-251.
Chained on 1ns-239 exactly as the card requires: the product file is 239's
returned and desk-mirrored EmbeddedVolumeState.swift sha256
d01ef715ff5e1579f541249e7636bed1099f3d1c11840cbe3b8aff969b14b61b (bridge
round 214: mirror verified, sums OK) plus this card's additions; diff against
239's return shows 0 lines removed, 33 added. The desk's S8 disposition
(ratified one-line fragment fix) touches the runner only, not the product
bytes this card chains on. Row milestone M1. No held Photon/Grain file was
read or used.

## What the product adds (EmbeddedVolumeState.swift, on top of 239)

- LaunchVolumeReading (initialVolume, initialMuted, effectiveAtStart), its doc
  comment stating it is a launch-time value, not the live sink state.
- static launchReading(initialVolume:muted:) -> Result<LaunchVolumeReading,
  MuteChangeRefusal>: validates through the existing isValidLevel, refuses
  .invalidLevel(value) with the value carried, effectiveAtStart 0 when muted
  else initialVolume. No clamp, no rounding, no repair. LaunchAudioState stays
  as it is. All seven check expectations reproduced with an independent
  reimplementation.

## Files

- EmbeddedVolumeState.swift      63f91fb0d594eaaa1954e0d3b53fd1d934bbda0b5cffa07d3a26418620098923  (product; 239 chain d01ef715 + this card)
- LAUNCHVOL-tests.swift          3676997411ed9bb29a7beb4df70aa6a3e743dedb42f7c8090e9e82989a8bd416  (runner, template shape, assertions byte for byte)
- base-EmbeddedVolumeState.swift e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5  (base export)
- gor-callsite-251.diff.txt      (the launch volume read reaching the typed reading, NOT_RUN on macOS)

## Tests

The runner follows packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift
exactly, module import GorAVPlaybackCore. 7 top-level check statements, none
in a loop, so the run must print ALL_CHECKS_PASS n=7.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so EmbeddedVolumeState.swift
# module glob: EmbeddedVolumeState.swift sha256 63f91fb0d594eaaa1954e0d3b53fd1d934bbda0b5cffa07d3a26418620098923
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       LAUNCHVOL-tests.swift -o .build/251-tests
LD_LIBRARY_PATH=.build ./.build/251-tests
```

Expected: ALL_CHECKS_PASS n=7, exit 0 (derived from the file before any run
and not adjusted after). Per the round-213 recipe correction, if the module
gains sibling sources the glob builds from the module directory with this
file inside it.

## Base run (NOT_RUN here, same prerequisite)

Same test file, module built from base-EmbeddedVolumeState.swift sha256
e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5.

Predicted red: the base has no launchReading and no LaunchVolumeReading (and
no MuteChangeRefusal, which the refusal type comes from), so the test does
not compile; the red names type 'EmbeddedVolumeState' has no member
'launchReading' at the S1 check. Stated per the base-run rule: base: does not
compile, launchReading/LaunchVolumeReading absent from
base-EmbeddedVolumeState.swift sha256 e95c97ab.

## Call-site diff caveat

gor-callsite-251.diff.txt is against the LATEST gor snapshot with line
numbers snapshot-stated, not desk-verified; per bridge round 187 the
Sources/gor/Engine path needs ops verification against the delivery tree
before it counts as a real call site. The launchConfig accessor in the diff
is a proposal.

## LEDGER row line (row LAUNCH-volume)

LAUNCH-volume: counted run used product sha256 63f91fb0d594eaaa1954e0d3b53fd1d934bbda0b5cffa07d3a26418620098923, run count n=7 (predicted
from the file before any run; NOT_RUN here, the ops run confirms the observed
count). Chain: 239's d01ef715 plus this card's additions, 0 lines removed.

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-251 since 2026-12-11 01:13 UTC.
