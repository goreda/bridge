# W-gdb-053 spatial 190d: e2 foundation contract pin (Types.swift full-file pin)
state: candidate
solver lab: in2tinct
reviewer lab: unclaimed
id: W-gdb-053

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the spatial lab (190d) was blocked on the unrecovered e2 foundation contract; the contract is recovered and byte-identical at the pin (Types.swift sha256 15d90863 at both goreda/gorav ae92fcc3 and pin 2112af0d), so the lab needs the exact full-file pin to build against.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: the FULL Types.swift pinned inline below (verified byte-identical against the pin checkout).

## expected behaviour
modules consume the e2 contract exactly as pinned: DecodedFrame stays the measurement/oracle shape with unchanged digest semantics (per-machine digest, asserted stable across two runs on the same host, NOT across hosts); the nine optional fields default nil (nil = not signaled, never an invented value); PresentationFrame requires PresentationBuffer + pixelFormat, carries the same optional fields and NO digest (measurement never rides the presentation path); FrameDecoder keeps vending DecodedFrame; CodecConfiguration.dovi(Data) holds actual container configuration bytes, never inferred packet payload; unsupported backends refuse typed; no HDR/EDR/FEL/native-rendering acceptance follows from these data types.

## exact call site and interface
Sources/BridgeVTDecode/Types.swift full file (pinned excerpt source1). Delivery: spatial module code against this contract + kits/spatial-190d-e2-pin/ checker.

## behaviour that must not change
digest semantics, nil-default rule and the DecodedFrame/PresentationFrame split are pinned; additive defaulted fields only.

## acceptance test (from the product repo)
python3 kits/spatial-190d-e2-pin/check.py kits/spatial-190d-e2-pin/fixtures.json exits 0; every contract row matches the pinned rule; a guessed non-nil optional fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/BridgeVTDecode/Types.swift (sha256 15d90863, lines 1-128 of 128, full file)
```swift id=source1
[product source removed 2026-12-25: 121 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: in2tinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"row": "DecodedFrame minimal init (digest only)", "expect": "all nine optional fields nil; digest recorded verbatim"}, {"row": "PresentationFrame requires pixelBuffer + pixelFormat", "expect": "typed construction; carries NO digest field"}, {"row": "CodecConfiguration.dovi(bytes)", "expect": "bytes are the actual container configuration bytes; inferred packet payload is refused typed"}, {"row": "guessed optional (stereoView set without signalling)", "expect": "row FAILS: nil means not signaled, never an invented value"}]
```

```python id=kit1
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"row": "nil_defaults", "expect": "nine optional color/HDR/stereo/projection fields default nil"},
 {"row": "signaled_values", "expect": "signaled values carried exactly into the optional fields"},
 {"row": "presentation_no_digest", "expect": "PresentationFrame has NO digest"},
 {"row": "dovi_config_only", "expect": "CodecConfiguration.dovi = actual container configuration bytes, never inferred packet payload"}
]

```

```text id=actual_run_log
PASS nil_defaults all nine optionals nil
PASS signaled_values carried exactly
PASS presentation_no_digest has no digest field
PASS dovi_config_only container bytes, never inferred
FAIL negative control caught: projection guessed flat without signalling
PASS negative control: guessed non-nil optional fails its row
spatial-190d-e2-pin: 4/4 contract rows PASS
```
