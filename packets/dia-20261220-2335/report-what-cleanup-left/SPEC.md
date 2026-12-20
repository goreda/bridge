# report-what-cleanup-left

Project: gor. Kind: change, implementation packet. Independent reviewer: 1ns.

This is a revision of the card cut at 19:20 and returned at 21:53 as a confirmed baseline gap. It supersedes that
packet as the thing to act on; the returned verdict is not re-opened.

Scope in one line: source-local, two files and two sites. Callers and consumers are verified on our side and are
NOT_RUN here. No other cleanup site in the tree is touched.

## Why this packet exists

Both cleanups remove with `try?` inside a `defer` and report nothing, so a removal that fails leaves a file behind
silently: `HLSVODSource.swift:75` over the `created` list, `NodeSourcePreparation.swift:43` over its one directory.

## Delivery base

- base SHA: `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce` (gorav main at capture).
- full source, shipped byte-exact: `files/src/HLSVODSource.swift` (161 lines, sha256 `f67ee45ee86448c0e896d865dabbccebcec333145ce3ee30596f20ee192ca1a1`) and
  `files/src/NodeSourcePreparation.swift` (149 lines, sha256 `d8292cd6fa0a43e0aeef228e8dd384653cc22046d3788db26e78e6d399e9251c`).
- pins and per-line hashes: `files/pins.tsv`, `files/anchors.tsv`. `sh run.sh` proves them against a bridge clone.
- the test skeleton `files/tests/CleanupLeftoversTests.swift` runs on Linux with `swift test` only: no Mac, no
  Xcode, no AppKit, no network. NOT_RUN.

## The lines the change touches

| line | what it is |
| --- | --- |
| `HLSVODSource.swift:74` | `var initial = Data(), total = 0, created: [URL] = [], complete = false` |
| `HLSVODSource.swift:75` | `defer { if !complete { for file in created { try? FileManager.default.removeItem(at: file) } } }` |
| `HLSVODSource.swift:84` | `try joined.write(to: destination, options: .atomic); created.append(destination)` |
| `HLSVODSource.swift:87` | `try Task.checkCancellation(); complete = true; return result` |
| `NodeSourcePreparation.swift:43` | `var success=false;defer{if !success {try? FileManager.default.removeItem(at:directory)}}` |
| `NodeSourcePreparation.swift:57` | `success=true` |

## Requested change

- Each cleanup keeps the paths it could not remove and hands them back beside the error the operation already raises.
  The caller-visible error contract does not change: `NodeSourcePreparation:23-27` still rethrows typed errors and
  maps the rest to `cache_io`.
- **The report is scoped to the operation's own files.** A path the cleanup never owned must never appear in it; a
  report that names a path it did not create is worse than the silent version it replaces.
- A fully successful cleanup reports **nothing** - no value at all, not an empty list a caller could mistake for a
  finding.
- Two files, two sites, nothing else. `HLSVODSource:20` and `:49` and `NodeSourcePreparation:20`/`:49` are not these
  defers and are out of scope.

## Product acceptance (NOT_RUN)

- `files/tests/CleanupLeftoversTests.swift`: T1 a single file refusing removal is named and nothing else is; T2 a
  fully successful cleanup reports nothing; T3 the Node directory refusing removal is named with the error contract
  unchanged; T4 the negative control - reporting a path that was actually removed, or returning an empty report on a
  successful run, fails.
- The failing-file double is the negative control's instrument; the positive control is T2.

## The LEDGER line

The return fills `files/LEDGER-template.tsv`. Its `ledger_line` names every base SHA the patch was applied to.

## What the desk verified, and what it did not

Verified at `4b651d8d8ff6ae24b576a7ca4522f1fafb867bce`: the six lines above and every byte in `files/src/` against `files/pins.tsv`. Not verified:
any runtime behaviour and any test result. The desk ran only `sh run.sh`.
