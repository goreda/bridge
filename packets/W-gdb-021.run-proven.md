# W-gdb-021 scripted loopback HTTP edge-case server kit
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-021

```packet-json
[product source removed 2026-12-25: 78 lines of product code; BLOCK 2536(a)]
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

```text id=rf1
[product source removed 2026-12-25: 352 lines of product code; BLOCK 2536(a)]
```

```text id=rf2
[product source removed 2026-12-25: 245 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
PASS dribble (1024B in 64B chunks, 0.30s; 11 constructor guards)
PASS trickle-headers (4 headers over 0.20s)
PASS range (206 honored/suffix/clamped, 416 unsatisfiable+empty-body, 400 non-digit syntax, ignored 200, partial 206+416)
PASS redirect (chain /start->/hop1->/hop2->/final; loop /a<->/b held 4 hops)
PASS chunked (4 data chunks + terminator, 1024B reassembled)
PASS gzip (298B wire -> 1024B decoded, wire bytes reproducible)
PASS length-mismatch (declared 1024B, got 768B then EOF)
PASS drop-mid-body (connection dropped after 512/1024B)
PASS slow-eof (terminating chunk held 0.40s)
loopback-server selftest: 9/9 scenarios PASS
```
