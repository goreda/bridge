# W-gdb-027 transport snapshot truthfulness vectors
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-027

```packet-json
[product source removed 2026-12-25: 33 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
transport snapshots (bytesRead, bufferAvailableBytes, eofObserved) must be truthful - an inferred percentage or guessed EOF shows the user a lying progress/buffer display. the snapshot type exists; there is no independent truthfulness vector set.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVFFmpegAdapter/ActiveTransportSnapshot.swift (sha256 5f0ea2a1, 42 lines, whole below); the active-transport-tests suite (16 PASS on Linux per STATUS.md at the pin).
- real test command: swift run active-transport-tests stays green.

## expected behaviour
scripted sources (local file + loopback HTTP) with known byte behavior and expected snapshot tables - including honest-unknown cases that must remain unknown, never inferred; a checker asserts a candidate surface reports exactly the table.

## exact call site and interface
ActiveTransportSnapshot's fields (pinned excerpt) are the asserted vocabulary.

## behaviour that must not change
the 16 existing checks stay green; unknown stays unknown (typed), never a guess.

## acceptance test (from the product repo)
the vector set replays green against the pinned snapshot producer; a seeded inferred value fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/ActiveTransportSnapshot.swift (sha256 5f0ea2a1, lines 1-42 of 42)
```swift id=source1
[product source removed 2026-12-25: 39 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"source":"local-file-1000B, 3 sequential reads 400+400+200","expect":{"bytesRead":"cumulative per-read sum 1000","bufferAvailableBytes":"last-read reported value","eofObserved":true},"rule":"bytesRead asserted per read event and as a cumulative sum, not from file size alone"},
 {"source":"loopback-no-length","expect":{"bytesRead":"measured","bufferAvailableBytes":"<not reported by source, stays nil>","eofObserved":"<not reported by source, stays nil>"},"rule":"honest absence, never inferred; capture() maps eof_reached==0 to nil, never false"}]
```
