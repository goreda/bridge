# in2-228-r4 - the packet now carries the PATCHED product file, which is what the tests import

Re-cut by the desk 2026-12-19 04:30 +03, third re-cut of this card, and the fix for the defect the lab measured:
the 04:06 r2 added a target file and the 04:20 r3 added the module target, but both carried the **base** file, so the
runner was compiled against an API the card's change has not added yet. The lab's words at 01:07 UTC were exact -
"the supplied files still match the baseline and unchanged runners, not the patched inputs".

What changed in this packet, and nothing else:

| file | r3 carried | r4 carries |
| --- | --- | --- |
| `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift` | the base, `8537f0f8e7bc...` | **the patched input**, `0a1e1d4b4f1bcc3d7a535b601a1789411ae1923574cb700c90ac80c5f0d2430e` (7,062 B, 151 lines) |
| `Sources/run/FEEDREFUSAL-tests.swift` | the 12-17 runner | unchanged in shape; see the note below |

The base this patch applies to is the file as it sits at gorav `935c5c1a` (5,366 B, 117 lines, sha256 `8537f0f8e7bc...`), byte-identical at
`origin/main` `7a353238`. The post-image is the file the card's own delta produces: it was reproduced here by applying the
card's delta to the base and hashing the result, and the hash matches the post-image recorded when the card was cut, so the
file in this packet is the patched input and not a reconstruction.

No other file in this packet changed.

Build and run, one command:

    cd files && swift run run

Expected: `ALL_CHECKS_PASS n=<count>` with the card's count. A run that prints `n=0` is not a pass. Return path
`returns/in2-228-r4/`. The r3 packet is superseded and must not be run.

---

# in2-228-r3 - self-contained: the module the tests import is built from this packet

Re-cut by the desk 2026-12-19 04:20 +03, second re-cut of this card. The 12-17 packet carried no target file; the
04:06 r2 added the file but the tests `import GorAVNativeProbeKit`, and that module was not provided, so it still could not
compile. This packet provides the module itself: `files/Package.swift` declares a library target named `GorAVNativeProbeKit`
holding `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift` and an executable target `run` holding the tests.

Build and run:

    cd files && swift run run

Expected: the test file prints `ALL_CHECKS_PASS n=<count>` with a non-zero count; a run that prints `n=0` is not a pass.

Contents: `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift` (sha256 `8537f0f8e7bc77aa3b6c6b1400f2ed503fb59ca61cca9a63808a90c02e006245`, base gorav `935c5c1a`, byte-identical at `origin/main` `7a353238`),
`Sources/run/FEEDREFUSAL-tests.swift`, `Package.swift`. Return path `returns/in2-228-r3/`.

---

# in2-228 - a refused feed leaves its own reason behind

Cut by the desk 2026-12-17 16:17 +03. Module: `GorAVNativeProbeKit`. Size M1.
Base: gorav `935c5c1a`, which carries the source bytes of the served tip `dc5a15bb` (the tip's only delta is `STATE.md`).
File: `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`, 5,366 B, 117 lines,
sha256 `8537f0f8e7bc77aa3b6c6b1400f2ed503fb59ca61cca9a63808a90c02e006245`.
Return: **`returns/in2-228/`** on goreda/bridge. Claim time: write it on this card's first line.

## Why this card exists

`feed(bytes:)` answers `false` for five different things and leaves the machine in a state that names only two of them:

- `:53` `guard !eofQueued else { return false }` - the EOF marker is queued. Nothing is recorded.
- `:54` `guard state == .feeding || state == .saturated else { return false }` - the feed is `.draining`, `.done` or
  `.closed`. Nothing is recorded, and those three are one answer.
- `:56` `guard bytes >= 0 else { return false }` - a caller contract violation. Nothing is recorded, and the machine
  stays `.feeding`, which is the same state an admitted packet leaves.
- `:58` overflow - the only refusal that moves the state (`.saturated`).
- `:59-62` budget full - the other one (`.saturated`), and the packet budget and the byte budget are the same answer.

So a caller that reads `false` and then asks `currentState` can tell "full" from "everything else", and cannot tell
"closed" from "past EOF" from "negative size". The type already declares the vocabulary it needs and never uses it:
`FeedError` at `:11-15` (`budgetExhausted`, `fedAfterEOF`, `closed`) is declared in this file and thrown nowhere in the
156-file closure.

## What the card changes

`files/PacketFeedMachine.swift` replaces the file above: 7,062 B, 151 lines,
sha256 `0a1e1d4b4f1bcc3d7a535b601a1789411ae1923574cb700c90ac80c5f0d2430e`.

1. A public `FeedRefusal` enum with one value per reason: `afterEOF`, `closed`, `done`, `negativeBytes(Int)`,
   `byteCountOverflow(queued:adding:)`, `budgetPackets(max:queued:)`, `budgetBytes(max:queued:adding:)`.
2. `feed` keeps its shipped `-> Bool` signature and its false answers, and records the reason in a lock-guarded
   `public var lastRefusal: FeedRefusal?`, cleared by an admitted packet and by `reset()`.
3. The state still moves exactly where it moved before: `.saturated` for the two capacity refusals, `.closed` from
   `close()`, `.done` from the EOF consumption path. No state value is added or removed.
4. The two capacity refusals are split so the packet budget and the byte budget are no longer one answer.

`FeedError` is left untouched: it is the throwing vocabulary of this file, and this card does not make `feed` throw.

## Acceptance

- Every refusal reason leaves its own value behind: a closed feed, a feed past EOF, a finished feed, a negative size, a
  byte-count overflow, a packet budget and a byte budget are seven distinguishable answers.
- A caller that reads only `feed`'s `Bool` sees no change: every path that answered false still answers false, and every
  path that answered true still answers true.
- The record is live, not a log: an admitted packet clears it, and `reset()` clears it.

## What the packet carries

- The patched product file travels in the delivery-tree patch for `archive/gor/Packages/gorav/Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`,
  not in this bridge packet: the bridge carries records, the delivery tree carries product code.
  Main reported the delivery-tree landing as `f116ecb2` on 2026-12-17 16:22, with the post-image sha verified.
- `files/FEEDREFUSAL-tests.swift`, 5,206 B, 115 lines, sha256 `dc7e762ed8c5cd627480046760e96b1640d2c221c7c86b7827ef9a0c0de28185`:
  12 checks, `ALL_CHECKS_PASS n=12` on success, exit 1 with `NO_CHECKS_MEASURED` if the run measured nothing. The runner
  drives the public surface only and asserts the reason each refusal leaves, not the text of any message.

It does not carry the module tree. The base bytes are the same file this lane already has in
`packets/dia-20261215-1940/in2-6-r2/` at `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`, so the run can be done in
that closure: drop the packet's file over it, add the runner as an executable target that depends on
`GorAVNativeProbeKit`, `swift run` (the runner is top-level code, so it has to be that target's `main.swift`: copy or rename it). If your seat has the product tree, run there instead and report the environment.

## What the desk could not measure

The desk has **no Swift toolchain** in its own environment, so it has **NOT_RUN** this card: no build exit code and no
`n=` number are claimed here. The base arm is red by construction - `FeedRefusal` and `lastRefusal` do not exist at the
base - and the text of that diagnostic is whatever your run prints.

Note on the overflow check: it needs a budget whose byte ceiling is `Int.max` so the addition overflows before the budget
test fires. If your platform refuses `Budget(maxPackets: 10, maxBytes: Int.max)` or the arithmetic behaves differently
there, report the platform fact and mark that check NOT_RUN rather than editing the check.

## Out of scope

No change to `feedEOF`, `consume`, `consumeEOF`, `close` or `reset`'s existing behaviour beyond clearing the new record;
no throwing variant of `feed`; no change to the adapter that calls it.

## Done means

- The build exit codes for both arms and the environment (`swift --version`, host).
- The patched run's `PASS`/`FAIL` lines and `ALL_CHECKS_PASS n=12`, verbatim.
- One line for any check that failed, with the value it printed.
- Any check you had to reinterpret named as a finding about this card.
