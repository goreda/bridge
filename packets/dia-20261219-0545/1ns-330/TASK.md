> **Renumbered 2026-12-19 05:45 +03: this card was cut as `1ns-325` at `packets/dia-20261219-0415/1ns-325/` and never reached the
> bridge; the automatic feed issued `1ns-325` for a different card (`docs/feed/specs/1ns-325/`), which landed
> first. The owner's ruling is that the desk keeps the 3xx block and the feed moves to 4xx, so this card is
> `1ns-330`. Nothing else changed: same base, same patched file, same checks.

card=330  base=189a8b7d  lines=181  sites=2  files=1  hunks=4  revision=r1  gates=linux

# 1ns-325: the lease ledger's two stage transitions name what they refuse

`FrameLeaseLedger` (contract C1) records lease stages and reports a bad **release** as a violation: an
unknown release and a double release are both counted, per session, with a bounded list. Its two other
transitions, `handedToPresenter` and `discardRequested`, answer nothing. Each one carries a single guard -
`if stages[k] == .allocated { ... }` - so every state that is not `.allocated` is a silent no-op with no
record of any kind.

## Why that is a defect and not a style preference

The ledger's own doc says "Handed is not released: only `released` closes a lease", and its composite key
says "the same handle number in another session is a different lease". Put together, the silent path is
reachable in the case the key was built for:

- a frame allocated under session 1 and handed under session 2 finds no entry, so the hand succeeds
  silently, the lease stays `.allocated` in session 1, and session 1's teardown reports it as a **leak**;
- the same handle handed twice, or handed after it was released, reads as a clean ledger.

So the ledger's most specific fault - a hand for a lease it does not know - is reported at teardown as a
leak in the wrong session, and the actual defect is never named. `noteDoubleRelease` exists because this
exact class ("a typed refusal instead of a silent unknown") was already applied at `released`; it was not
applied at the two transitions.

## The consumer, measured rather than assumed

`FrameLeaseLedger` has no other reference inside the 149-file closure, so this card does not rest on one:
the consumer is the decoder adapter, and it exists. The in2 lane's shipped driver holds the ledger -
`packets/dia-20261212-1130/in2-207/files/FFmpegSoftwareDecoder.swift:438`,
`private let leases = FrameLeaseLedger()` - and calls `allocated` / `released` on it. The two transitions
in this card are the same adapter's calls for the hand and the discard path.

## Base, verified

`Sources/GorAVNativeProbeKit/NativeProbe.swift`, 181 lines, 10,517 bytes,
sha256 `189a8b7dc53029717fa6b9787a9d9cb11b06f3ea7801c759a7bc60fa39682d82`,
blob `c67937a952510f57bac7625a4898ee1332851ac8`.

Read at gorav main `935c5c1a` (the `in2-6-r2` packet's copy of the module) and **byte-identical** to the
copy in `snapshots/main-bytes/gorav-4b651d8d-modules` at gorav main `4b651d8d`: the two files hash the
same, `cmp` reports no difference, so this base is not a guess about which capture is current - the file
did not move between those two refs. The card names the newer of the two.

## The delta

```
hunks=4  added=84  removed=4  patched_sha256 a51697cfdc8cc423932991f85f8642a74bcb95f702d67dfd05111c36359973c1
patched lines=264  patched bytes=15,023
```

- `TransitionRefusal: Error, Sendable, Equatable` - `unknownHandle(UInt64)`, `alreadyReleased(UInt64)`,
  `duplicateHand(UInt64)`, `alreadyDiscarded(UInt64)`, `handed(UInt64)`, and `retryable == false` for all
  five: none of them improves by asking again.
- `TransitionOutcome` - `applied(Stage)` / `refused(TransitionRefusal)`.
- `handOutcome(_:session:)` and `discardOutcome(_:session:)` name the cause and leave the stage exactly as
  they found it on every refusal. A hand only ever moves `.allocated` to `.handedToPresenter`; a discard
  request only ever moves `.allocated` to `.discardRequested`. A hand after `released` does **not** reopen
  the lease.
- `handedToPresenter(_:session:)` and `discardRequested(_:session:)` keep their signatures and now delegate
  to the outcomes. A refused transition changes nothing, exactly as before.
- `transitionFaults`, `transitionFaults(session:)` and `transitionFaultListSnapshot` - an exact count per
  session and a bounded list of 64, the same shape as the existing violation counters.

## What does not change, stated rather than left to the diff

- **`violations` keeps its meaning.** A refused transition is a *fault*, not a lease violation, and the two
  counters never mix. `violations` and `violations(session:)` return the same numbers they do today for
  every input. The card adds a counter instead of redefining one.
- `allocated`, `released`, `noteDoubleRelease`, `stage`, `outstanding`, `leaks`, `close` are untouched.
- `LeaseTable.swift` in the same module is untouched. Its `acquire` half is card `1ns-006a` and this card
  does not overlap it.
- No existing public declaration is removed or renamed.

## The checks

`files/LEASE-TRANSITION-tests.swift`, 171 lines, sha256
`8e0181084f5d11ca0637e37198ff538da6781035c97d9835caa7cb5713a27f18`, **n=12**:

| # | What it proves |
| --- | --- |
| S1 | the ordinary hand moves an allocated lease, and it is still outstanding |
| S2 | a hand for a handle this session never allocated is refused and creates nothing |
| S3 | a second hand is `.duplicateHand` and the stage does not move |
| S4 | a hand after `released` is refused and the lease is not reopened |
| S5 | a discard request moves an allocated lease, same shape as the hand |
| S6 | a second discard request is `.alreadyDiscarded` |
| S7 | a discard request after the hand is refused as `.handed` |
| S8 | a discard request for an unknown handle is refused and creates nothing |
| S9 | the cross-session hand is refused, and the lease stays attributed to the allocating session |
| S10 | `violations` stays at 0 through every refusal: the counters do not mix |
| S11 | faults counted exactly, split by session, listed in order |
| S12 | the preserved void API changes nothing on a refusal, and allocate -> hand -> release still closes the lease once |

## Run

The module is in the Linux closure (atomics -> GorAVCore -> GorAVNativeProbeKit), rule 42's order:

```
clang -c -fPIC Sources/GorAVCAtomics/gorav_atomics.c -o atomics/gorav_atomics.o
ar rcs atomics/libGorAVCAtomics.a atomics/gorav_atomics.o
swiftc -emit-module -emit-library -module-name GorAVCore -I atomics -L atomics -lGorAVCAtomics \
    Sources/GorAVCore/*.swift -o build/libGorAVCore.so
swiftc -O -I build -L build -lGorAVCore -lGorAVCAtomics \
    Sources/GorAVNativeProbeKit/*.swift main.swift -o lease-transition-checks
./lease-transition-checks
```

`main.swift` is `files/LEASE-TRANSITION-tests.swift`. Expected on the patched tree: twelve `PASS` lines,
`LEASE-TRANSITION CHECKS n=12 failures=0`, then `ALL_CHECKS_PASS n=12`, exit 0. On the base tree the build
is expected to fail to compile the runner on the absent `handOutcome`/`discardOutcome`, which is the red
proof that the checks test the new API and not something already there.

## Evidence at the desk

**NOT_RUN.** No Swift toolchain on any seat this desk can reach, so no compile and no run were performed
here, and this card claims none. The base and patched files were written and diffed by a script: the diff
is 84 added lines and 4 removed, the 4 removed lines are the two old one-line bodies and their
signatures, and nothing else in the file changes. That is a reading of the bytes, not a run.

The seat that runs this card is the one that has the toolchain; the two result lines it produces are the
card's acceptance, and the desk does not write them in advance.

## Boundaries

- This card does not decide what the caller should *do* with a refusal. It makes the refusal nameable and
  leaves every call site as it is.
- It does not add violation counting for transitions; that would change `violations` for existing
  behaviour and is a separate decision.
- It does not touch `LeaseTable`, `PacketFeedMachine`, `DemuxerPolicy` or `GorAVSeekContract`.
