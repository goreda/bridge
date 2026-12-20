# implement-hls-state-recovery

Project: gor. Kind: change, implementation packet. Independent reviewer: 1ns.

Scope in one line: this is source-local work. The state machine and its tests are what 1ns delivers; every caller,
construction site and consumer is verified on our side and is NOT_RUN there.

## Why this packet exists

The 18:14 card `hls-state-stays-failed` came back as a measure verdict with a correction: `failed` is not absorbing,
but a successful non-empty refresh writes `"playing"` only from `"init"`/`"reconnecting"`. The gap is real and the
change was never made. This packet is the delivery base for it. The 18:14 verdict is not re-opened.

## Delivery base

- base SHA: `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce` (gorav main at capture).
- full source, shipped byte-exact: `files/src/LabHLSPlaylist.swift`, 348 lines, sha256 `69d3253200aa3a241193fffec4134abfa1c7b80c41d24aa245f3789b41a090a0`.
- pins and per-line hashes: `files/pins.tsv`, `files/anchors.tsv`. `sh run.sh` proves them against a bridge clone.
- the test skeleton runs on Linux with `swift test` only: no Mac, no Xcode, no AppKit, no network. It is
  `files/tests/LabHLSPlaylistStateTests.swift`, NOT_RUN.

## The lines the change touches

| line | what it is |
| --- | --- |
| `:308` | `failures = 0` - the successful refresh clears the counter |
| `:309` | `if state == "init" \|\| state == "reconnecting" { state = "playing" }` - the revival set |
| `:310` | `if m.ended && out.isEmpty { state = "ended" }` |
| `:311` | `return out` - segments are served while `state` still reads `"failed"` |
| `:327` | `if failures > maxFailures { state = "failed"; return nil }` |
| `:325-330` | `fetchFailed` - the retry ladder, unchanged by this card |

## Requested change

- A refresh that returns a non-empty segment list leaves `state` not-`"failed"`; `"playing"` is the answer unless
  `:310` sets `"ended"`.
- No new state name, no new stored field: the existing five assignment sites keep their meaning.
- The retry ladder `:325-330` and the empty-refresh early return are unchanged.

## Product acceptance (NOT_RUN)

- `files/tests/LabHLSPlaylistStateTests.swift`: T1-T4 as named in the skeleton, including the negative control that
  leaves the revival set unchanged. It must pass on Linux.
- Nothing about callers or user-visible effects is asked of this lane.

## The LEDGER line

The return fills `files/LEDGER-template.tsv`. Its `ledger_line` names every base SHA the patch was applied to.

## What the desk verified, and what it did not

Verified at `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce`: the six lines above, the single `"playing"` assignment at `:309`, and every byte in
`files/src/` against `files/pins.tsv`. Not verified: any runtime behaviour and any test result. The desk ran only
`sh run.sh`.
