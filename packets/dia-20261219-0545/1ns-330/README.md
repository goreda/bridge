# 1ns-325 packet: the lease ledger's two transitions name what they refuse

Card: `TASK.md`. Base: gorav main `935c5c1a`, `Sources/GorAVNativeProbeKit/NativeProbe.swift`
(181 lines, sha256 `189a8b7d...`). Patched: 264 lines, sha256 `a51697cf...`.

## One command

    swift run lease-transition-checks

The package builds `GorAVCAtomics` -> `GorAVCore` -> `GorAVNativeProbeKit` and runs the twelve checks in
`Sources/lease-transition-checks/main.swift`. Expected on this tree: twelve `PASS` lines, then
`LEASE-TRANSITION CHECKS n=12 failures=0` and `ALL_CHECKS_PASS n=12`, exit 0. `swift build` alone builds
without running.

## What is in the tree

- `Sources/GorAVCAtomics`, `Sources/GorAVCore` - the module's compile closure at the same pin, byte for
  byte from `packets/dia-20261215-1940/in2-6-r2/`. Not touched by this card.
- `Sources/GorAVNativeProbeKit` - the five files of the module at the pin, with `NativeProbe.swift`
  replaced by the patched file. The other four are byte-identical to the pin; `files/BASE-SHA256.txt`
  records every hash.
- `Sources/lease-transition-checks/main.swift` - the runner, identical to
  `files/LEASE-TRANSITION-tests.swift`.
- `files/` - the review surface: the base file, the patched file, the delta patch, the runner, and the
  hash table.

## What the desk did not do

No compile and no run. There is no Swift toolchain on any seat this desk can reach, so the card ships
**NOT_RUN** with that reason and claims no result line. The red proof is stated as an expectation, not as
a measurement: on the base tree the runner does not compile, because `handOutcome` and `discardOutcome` do
not exist there.
