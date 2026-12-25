# W-gdb-051 195b-B7 HTTP range transport: consuming pin
state: candidate
solver lab: 1nstinct
reviewer lab: unclaimed
id: W-gdb-051

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the range transport (195b-B7) feeds the player's progress/buffer display; without the pinned snapshot semantics it can lie about bytes read, buffering and EOF.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0286/B7; the lab module implements against the pinned interface below.

## expected behaviour
a transport module feeding ActiveTransportSnapshot truthfully per the pinned producer: bytesRead Int64? is the AVIO bytes_read counter, cumulative across reads INCLUDING probe reads and rereads (pinned source comment) - never network-only unique bytes, never body-only, never file position; bufferAvailableBytes Int? only when the source reports it, else nil; eofObserved Bool? true only when observed, nil otherwise (never false-as-default); range requests carry exact byte ranges; cancel interrupts in bounded time; the pinned W-gdb-027 snapshot-truthfulness rules apply as the acceptance vocabulary.

## exact call site and interface
ActiveTransportSnapshot.swift (pinned excerpt) is the snapshot producer contract; the transport module slots behind the avformat provider seam (W-gdb-049 option set); delivery as transport code + kits/b7-transport-pin/ synthetic-server fixtures.

## behaviour that must not change
snapshot nil-semantics (absence stays nil, never inferred) and the AVIO bridge read/seek fence are untouched.

## acceptance test (from the product repo)
python3 kits/b7-transport-pin/check.py kits/b7-transport-pin/fixtures.json exits 0 against its synthetic server; snapshot rows match goldens; a guessed non-nil field fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/ActiveTransportSnapshot.swift (sha256 5f0ea2a1, lines 1-42 of 42)
```swift id=source1
[product source removed 2026-12-25: 39 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: 1nstinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"transfer": "1000B range GET, 3 reads 400+400+200", "expect": {"bytesRead": "cumulative 1000", "eofObserved": true}}, {"transfer": "unsized loopback", "expect": {"bufferAvailableBytes": null, "eofObserved": null}, "rule": "nil until reported, never inferred"}, {"transfer": "16384-byte probe read, then range 50000-99999 (50000 body bytes)", "expect": "single Range request with exact byte range; bytesRead = cumulative AVIO counter = probe bytes + range body bytes + any rereads (e.g. 66384 with no rereads), never body-only"}]
```

```python id=kit1
[product source removed 2026-12-25: 84 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"transfer": "range_get_1000", "detail": "1000B range GET, 3 reads 400+400+200",
  "expect": {"bytesRead": "cumulative 1000", "eofObserved": true}},
 {"transfer": "unsized_loopback",
  "expect": {"bufferAvailableBytes": null, "eofObserved": null},
  "rule": "nil until reported, never inferred"},
 {"transfer": "probe_then_range", "detail": "16384-byte probe read, then range 50000-99999 (50000 body bytes)",
  "expect": "single Range request with exact byte range; bytesRead = cumulative AVIO counter = 66384 with no rereads, never body-only"}
]

```

```text id=actual_run_log
PASS range_get_1000 bytesRead=1000 eof=True
PASS unsized_loopback unreported fields stay nil
PASS probe_then_range bytesRead=66384 range=[50000,100000)
PASS negative control: body-only bytesRead rejected
b7-transport-pin: 3/3 rows PASS
```
