# W-gdb-024 demux parity golden digest kit
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-024

```packet-json
[product source removed 2026-12-25: 36 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
demux parity is asserted by a runner, but there are no independent golden digest tables for synthetic interleaved streams (B-frame reorder, no-timestamp packets, corrupt tail), so a packet-order regression can ship as A/V desync.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/demux-parity-tests/DemuxParity.swift (sha256 8d64bede; first 60 lines below) - the parity surface.
- real test command: swift run demux-parity-tests <fixture> (existing; args per suite README/STATUS).

## expected behaviour
a generator emitting synthetic stream descriptions plus golden digest tables (packet sequence, pts/dts order, duration) and a checker replaying a candidate demuxer's emitted stream against the golden table; covers the three classes above.

## exact call site and interface
DemuxParity's comparison vocabulary (pinned excerpt); kit = generator + goldens + checker.

## behaviour that must not change
the existing parity suite stays green; synthetic streams only - no media bytes.

## acceptance test (from the product repo)
goldens reproduce byte-identically from the generator; one permuted packet order fails the checker.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/demux-parity-tests/DemuxParity.swift (sha256 8d64bede, lines 1-34 of 91)
```swift id=source1
[product source removed 2026-12-25: 32 lines of product code; BLOCK 2536(a)]
```

### Sources/demux-parity-tests/DemuxParity.swift (sha256 8d64bede, lines 36-60 of 91)
```swift id=source1_1
[product source removed 2026-12-25: 24 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"stream":{"video":{"codec":"h264","gop":24,"bframes":2},"audio":{"codec":"aac","frameMs":21.33}},"golden":{"packetOrder":"<deliverable digest>","ptsMonotonicAfterReorder":true,"durationSeconds":4.0}}
```
