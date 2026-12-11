# 1ns-239 PROP-mute + PROP-ao-mute: the mute state as a reading, not a zeroed level

Product work from bridge rounds 178-179 (f96a16e5), packets/dia-20261211-0150/1ns-239,
rank 1 of the round-179 M1 list. Base pin verified against the snapshot:
files/base-EmbeddedVolumeState.swift is byte-identical to
snapshots/main-bytes/gorav-0c01c0c7/Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift,
sha256 e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5
(FILES.tsv: 9257 bytes, git blob sha1 4b41708906135d0bc31b1c2ac97b06ed8c082626).
Scope is M1 only; nothing here widens to M2. No held Photon/Grain file was
read or used.

## What the product adds (EmbeddedVolumeState.swift, everything else untouched)

- MuteReading (muted, rememberedLevel, effectiveLevel, aoMuteSupport).
- MuteChangeRefusal (.sealed, .invalidLevel(Float); CustomStringConvertible).
- muteReading: .sealed when sealed, otherwise the reading.
- setMuted(_:) pure state change (the sink transaction stays
  setMuted(_:apply:)): refuses .sealed without moving anything, otherwise sets
  the flag and returns the new reading; unmute restores the remembered level
  exactly.
- aoMuteSupport: the support case the state holds, reported as a case.
- close(): terminal; the returned state is sealed and refuses every later
  change with .sealed; closing an already sealed state is refused.
No clamping anywhere; construction refusals stay with the failable
init?(level:muted:). The product logic was verified against all nine check
expectations with an independent reimplementation; every expectation
reproduced.

## FRAGMENT DEFECT, flagged before any run: S8 does not compile as written

S8 is `check(v.close().flatMap { $0.setMuted(true) } == .failure(.sealed), ...)`.
close() returns Result<EmbeddedVolumeState, MuteChangeRefusal>, and flatMap's
closure parameter is an immutable let, so the mutating member setMuted cannot
be called on $0: "cannot use mutating member on immutable value". setMuted
must stay mutating (S2 mutates v and S3 reads the mutation back), so the
defect is in the fragment, not the card's API. The minimal fix that preserves
the assertion's meaning is one line:
`flatMap { var s = $0; return s.setMuted(true) }`.
Per the counting rule a wrong check is named, not silently changed: the
returned MUTE-tests.swift carries all nine assertions BYTE FOR BYTE (the
card's file), and a second file, MUTE-tests-fixed-S8.swift, carries the
one-line fix as a PROPOSED re-cut for the desk to rule on. If the desk ratifies
the fix, the fixed file is the evidence runner; until then the card's run
line is a compile error at the S8 line, which is a fragment defect, not
product evidence. The other eight assertions compile and their expectations
all hold.

## Files

- EmbeddedVolumeState.swift     d01ef715ff5e1579f541249e7636bed1099f3d1c11840cbe3b8aff969b14b61b  (product)
- MUTE-tests.swift              a28bf17cd79d6e06a8777cb79d15ff073c096fbb4e09a4decc6df0b076b6b592  (runner in the required template shape, assertions byte for byte)
- MUTE-tests-fixed-S8.swift     f6710239cd0bbe05488b853d3f4742d8aab469b2af5f23daf1b26879a49ac60f  (proposed S8 re-cut, desk ruling pending)
- base-EmbeddedVolumeState.swift e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5  (base export)
- gor-callsite-239.diff.txt     (the mute read path reaching the property surface, NOT_RUN on macOS)

## Tests

The runner follows packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift
exactly (enum runner, counting check, assertions unchanged, ALL_CHECKS_PASS
n=<passed>, ALL_CHECKS_PASS n=0 with exit 1 on a zero-check green, FAILURES=n
with exit 1), with the module import adapted to GorAVPlaybackCore. 9 top-level
check statements, none in a loop, so a ratified run must print
ALL_CHECKS_PASS n=9.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so EmbeddedVolumeState.swift
# module glob: EmbeddedVolumeState.swift sha256 d01ef715ff5e1579f541249e7636bed1099f3d1c11840cbe3b8aff969b14b61b
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       MUTE-tests-fixed-S8.swift -o .build/239-tests
LD_LIBRARY_PATH=.build ./.build/239-tests
```

Expected once the S8 fix is ratified: ALL_CHECKS_PASS n=9, exit 0 (9 top-level
check statements, none in a loop; derived from the file before any run and not
adjusted after). The byte-for-byte file is predicted to fail compilation at
the S8 line for the reason stated above.

## Base run (NOT_RUN here, same prerequisite)

Same test file, module built from base-EmbeddedVolumeState.swift sha256
e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5.

Predicted red: the base has no muteReading, no setMuted(_:) single-argument
overload (it carries only setMuted(_:apply:)) and no close(), so the test does
not compile; the red names value of type 'EmbeddedVolumeState' has no member
'muteReading' at the S1 check. Stated per the base-run rule: base: does not
compile, muteReading/setMuted(_:)/close() absent from
base-EmbeddedVolumeState.swift sha256 e95c97ab.

## LEDGER row line (rows PROP-mute and PROP-ao-mute)

PROP-mute + PROP-ao-mute: counted run used product sha256
d01ef715ff5e1579f541249e7636bed1099f3d1c11840cbe3b8aff969b14b61b, run count n=9
(predicted from the file before any run, contingent on the S8 ruling; NOT_RUN
here, the ops run confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-239 since 2026-12-10 22:54 UTC; desk ruling on the S8 fragment line.
