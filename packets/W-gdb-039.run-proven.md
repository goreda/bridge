# W-gdb-039 source-open refusal taxonomy vectors
> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.

state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-039

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
source-open failures must surface as typed refusals (missing file, zero-byte, unsupported codec, corrupt header, truncated moov, timeout, permission) - a generic failure hides the cause from the user and the gate.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/refusal-tests/RefusalTests.swift (sha256 0a52b823; first 50 lines below) and Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift (sha256 abd87be3, whole below).
- real test command: swift run refusal-tests stays green.

## expected behaviour
a vector set mapping each bad-input class to its typed refusal token - never a generic failure, never a partial success; generator creates the synthetic bad inputs; expected token table per input.

## exact call site and interface
the refusal vocabulary in the pinned suite + SourceOpenOptions (excerpts) is asserted.

## behaviour that must not change
existing refusal checks stay green; no real network faults - synthetic inputs only.

## acceptance test (from the product repo)
every vector produces its exact typed token; a genericized failure (negative control) fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/refusal-tests/RefusalTests.swift (sha256 0a52b823, lines 1-50 of 94)
```swift id=source1
[product source removed 2026-12-25: 44 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift (sha256 abd87be3, lines 1-113 of 113)
```swift id=source2
[product source removed 2026-12-25: 107 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"inputClass":"zero-byte-file","expect":"typed failed row, never opened(...)"},{"inputClass":"truncated-moov","expect":"typed failed row naming the truncation"},{"inputClass":"unsupported-codec","expect":"typed refused row"}]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2248 lines of product code; BLOCK 2536(a)]
```
