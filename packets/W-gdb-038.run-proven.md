# W-gdb-038 DV RPU side-data bytes-preserving fixtures
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-038

```packet-json
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
Dolby Vision RPU side data must survive the DVRPUSideData read path byte-exact (bytes + fnv1a64) with a truthful headerStatus; a silent corruption ships as wrong colors or a fallen-back-to-SDR picture with no error.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVDolbyVision/DVRPUSideData.swift (sha256 cffc14e1; first 50 lines below).
- real test command: the returned fixtures run against the pinned parser on Linux.

## expected behaviour
concrete DV RPU byte fixtures (generator + oracle verified against the pinned DVRPUAnnexB.c, compiled and run locally) with bytes-preserving read goldens: fixture bytes -> syncRead -> .ok(observation), observation.bytes == fixture bytes, observation.fnv1a64 == dvFnv1a64(bytes), headerStatus golden per fixture. Degraded headers (truncated, bad CRC) still produce .ok with the typed degraded headerStatus; .corrupt is reserved for producer-malformed/empty fetches; absent fetches produce .absent. no pixel data, no licensed streams, no HDR10/HLG scope.

## exact call site and interface
DVRPUSideData's parse surface (pinned excerpt) plus the static-metadata types at the same pin are asserted.

## pinned ABI decisions (integrator, 2026-11-15; parse ABI pinned - round-trip claim corrected)
DVRPUSideData.swift at the pin (excerpt above + these declarations):
- dvRPUBufferSideDataKind: Int32 = 23; dvRPUMaxBytes = 1_048_576; public func dvFnv1a64(_ bytes: [UInt8]) -> UInt64
- public enum DVRPUSideDataFetch { absent, ok([UInt8]), refusedOversize(size: Int, limit: Int), malformed(reason: String), unavailable(reason: String) }, produced via protocol DVRPUFrameBorrow.dvFetchSideData(_ kind: Int32, maxBytes: Int)
- public enum DVRPUSideData { static syncFetch<B: DVRPUFrameBorrow>(_: B) -> (DVRPUSideDataFetch, DVRPUContext); syncRead -> DVRPUReadResult }; DVRPUReadResult { absent, corrupt(reason: String), rejectedOversize(size: Int, limit: Int), unavailable(reason: String), ok(DVRPUObservation) }
- public struct DVRPUObservation { bytes: [UInt8]; byteCount: Int; fnv1a64: UInt64; context: DVRPUContext; headerStatus: DVRPUHeaderStatus } - typed construction: oversize input yields nil, never a trap; DVRPUHeaderStatus { parsed(profileGuess: UInt32), malformed, crcMismatch, semanticRejected, parseUnavailable(reason: String) }
- there is NO public assemble/serialize entry (r4.3: assembly from raw parts is internal by design). the round-trip ABI is therefore BYTES-PRESERVING: fixture bytes -> syncRead -> .ok(observation) -> observation.bytes == fixture bytes AND observation.fnv1a64 == dvFnv1a64(fixture bytes), with headerStatus goldens per fixture (parsed(profileGuess:) / malformed / crcMismatch). the earlier parse->serialize wording is corrected.

## behaviour that must not change
existing color/DV checks stay green; unknown profile data is preserved, not dropped.

## acceptance test (from the product repo)
every fixture preserves bytes + fnv1a64 exactly and matches its headerStatus golden; a truncated or CRC-broken block yields .ok with the typed degraded headerStatus (never a trap); a producer-malformed or empty fetch yields .corrupt; an absent fetch yields .absent.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVDolbyVision/DVRPUSideData.swift (sha256 cffc14e1, lines 1-50 of 246)
```swift id=source1
[product source removed 2026-12-25: 46 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"fixtures":[{"fixture":"dv-rpu-p8-valid","bytesHex":"19080008404236c000ee8db12380","expect":{"readResult":"ok","bytesPreserved":true,"fnv1a64":"d8135198627a78cb","headerStatus":"parsed(profileGuess: 8)"}},{"fixture":"dv-rpu-badcrc","bytesHex":"19080008404236c000ef8db12380","expect":{"readResult":"ok","bytesPreserved":true,"fnv1a64":"3c6dc615a7b39ea4","headerStatus":"crcMismatch"}},{"fixture":"dv-rpu-truncated","bytesHex":"1908000840","expect":{"readResult":"ok","bytesPreserved":true,"fnv1a64":"082d28ed18e5b034","headerStatus":"malformed"}},{"fixture":"fetch-absent","expect":{"readResult":"absent"}},{"fixture":"fetch-malformed-zero-length","expect":{"readResult":"corrupt","trap":false}}],"oracle":"rows 1-3 verified against pinned Sources/GorAVDVRPU/src/DVRPUAnnexB.c compiled and run locally: gorav_dv_parse_rpu_header rc 0/-2/-1 maps to parsed(profileGuess: 8)/crcMismatch/malformed; fnv1a64 from gorav_dv_fnv1a64"}
```

```python id=kit1
[product source removed 2026-12-25: 61 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
{
 "fixtures": [
  {
   "fixture": "dv-rpu-p8-valid",
   "bytesHex": "19080008404236c000ee8db12380",
   "expect": {
    "readResult": "ok",
    "bytesPreserved": true,
    "fnv1a64": "d8135198627a78cb",
    "headerStatus": "parsed(profileGuess: 8)"
   }
  },
  {
   "fixture": "dv-rpu-badcrc",
   "bytesHex": "19080008404236c000ef8db12380",
   "expect": {
    "readResult": "ok",
    "bytesPreserved": true,
    "fnv1a64": "3c6dc615a7b39ea4",
    "headerStatus": "crcMismatch"
   }
  },
  {
   "fixture": "dv-rpu-truncated",
   "bytesHex": "1908000840",
   "expect": {
    "readResult": "ok",
    "bytesPreserved": true,
    "fnv1a64": "082d28ed18e5b034",
    "headerStatus": "malformed"
   }
  },
  {
   "fixture": "fetch-absent",
   "expect": {
    "readResult": "absent"
   }
  },
  {
   "fixture": "fetch-malformed-zero-length",
   "expect": {
    "readResult": "corrupt",
    "trap": false
   }
  }
 ],
 "oracle": "rows 1-3 verified against pinned Sources/GorAVDVRPU/src/DVRPUAnnexB.c compiled and run locally: gorav_dv_parse_rpu_header rc 0/-2/-1 maps to parsed(profileGuess: 8)/crcMismatch/malformed; fnv1a64 from gorav_dv_fnv1a64"
}
```

```python id=kit2
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
PASS dv-rpu-p8-valid bytes+fnv identical, headerStatus=parsed(profileGuess: 8)
PASS dv-rpu-badcrc bytes+fnv identical, headerStatus=crcMismatch
PASS dv-rpu-truncated bytes+fnv identical, headerStatus=malformed
PASS fetch-absent -> .absent
PASS fetch-malformed-zero-length -> .corrupt, no trap
PASS negative control: mutated bytes change the fnv golden
hdr-roundtrip: all fixtures bytes+fnv identical PASS
```
