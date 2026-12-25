# W-gdb-021 scripted loopback HTTP edge-case server kit
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-021

```packet-json
[product source removed 2026-12-25: 32 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
rows 54/61/62/64 (remote audio/video open, transport snapshots) each spawn ad-hoc python loopback servers; there is no shared scripted edge-case server, so edge behaviors (dribble, range, drop mid-body) are covered unevenly and new remote code ships untested against them.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/remote-source-tests/main.swift (sha256 b7bfea62) - one of the ad-hoc servers to unify; scripts/ci/native-harness-map-195b.md (same pin) - the four rows that need the kit.
- real test command: swift run remote-source-tests (13 PASS on Linux with the http/tcp kit).

## expected behaviour
a python-stdlib-only scripted server kit: dribbled bodies, trickled headers, range honored/ignored/partial, redirect chains/loops, chunked/gzip, content-length mismatch, drop mid-body, slow EOF; each scenario behind one typed switch with a request log; reusable by any client transport test.

## exact call site and interface
the kit's scenario API is the deliverable; the pinned suite shows the consumer pattern.

## behaviour that must not change
the existing 13+23+5+16 checks across the four rows stay green; loopback only - no external endpoints, no credentials.

## acceptance test (from the product repo)
the kit replays every existing loopback leg green plus its new scenarios; a scenario switch produces exactly its scripted behavior (request log shown).

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/remote-source-tests/main.swift (sha256 b7bfea62, lines 1-60 of 115)
```swift id=source1
[product source removed 2026-12-25: 56 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```python id=fixtures1
from kit import ScenarioServer
srv = ScenarioServer(scenario="range-honored", dribble=None)
# GET /clip -> 200 full; GET with Range: bytes=100- -> 206 partial; request log records every hop
```
