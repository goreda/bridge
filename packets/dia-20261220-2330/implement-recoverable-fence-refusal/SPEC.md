# implement-recoverable-fence-refusal

Project: gor. Kind: change, implementation packet. Independent reviewer: 1ns.

Scope in one line: this is source-local work. The typed refusal and its tests are what 1ns delivers; every
construction site, caller and consumer is verified on our side and is NOT_RUN there.

## Why this packet exists

The 18:14 card `fence-refusal-aborts` came back as a measure verdict: `GenerationFence.init()` at `:312` is
non-throwing, its only refusal answer is `fatalError` at `:316`, and no caller can see the refusal coming. The change
was never made. This packet is the delivery base for it. The 18:14 verdict is not re-opened.

## Delivery base

- base SHA: `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce` (gorav main at capture).
- full source, shipped byte-exact: `files/src/TimingLedger.swift`, 781 lines, sha256 `cfbcffdee47c245f98d0a6f203004df08c494bdf0ad17000bf562cecfaa77b16`.
- pins and per-line hashes: `files/pins.tsv`, `files/anchors.tsv`. `sh run.sh` proves them against a bridge clone.
- the test skeleton runs on Linux with `swift test` only: no Mac, no Xcode, no AppKit, no network. It is
  `files/tests/GenerationFenceRefusalTests.swift`, NOT_RUN.

## The lines the change touches

| line | what it is |
| --- | --- |
| `:307` | `public final class GenerationFence: @unchecked Sendable {` |
| `:312` | `public init() {` - non-throwing, non-failable |
| `:313-314` | the comment that records the bring-up choice ("the only honest failure is a loud one, never a non-atomic fallback") |
| `:315` | `guard let cell = AtomicU64(1), let fenced = AtomicU64() else {` |
| `:316` | `fatalError("GenerationFence: C atomic cell allocation refused")` |
| `:318` | `self.cell = cell; self.fenced = fenced` |

## Requested change

- The refusal becomes a value the caller can handle: a typed thrown error or a failable initializer, chosen by the
  implementation and stated in the return. The process must not terminate on refusal.
- No non-atomic fallback on the refusal path - `:313-314` forbids it and this card keeps that rule.
- The comment at `:313-314` is updated to describe the new answer; the success path (`active`, `fencedCount`,
  `advance`, `setActive`) is unchanged.
- Nothing about construction sites or callers is asked of this lane.

## Product acceptance (NOT_RUN)

- `files/tests/GenerationFenceRefusalTests.swift`: T1-T4 as named in the skeleton, including the negative control
  that still terminates. It must pass on Linux.
- The desk did not measure whether the allocation can fail in practice, and this card does not claim it can.

## The LEDGER line

The return fills `files/LEDGER-template.tsv`. Its `ledger_line` names every base SHA the patch was applied to.

## What the desk verified, and what it did not

Verified at `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce`: the seven lines above, that `init` carries no `throws` at the base, and every byte in
`files/src/` against `files/pins.tsv`. Not verified: any runtime behaviour and any test result. The desk ran only
`sh run.sh`.
