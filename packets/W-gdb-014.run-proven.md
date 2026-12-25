# W-gdb-014 B4 stereo/projection metadata (rewrites W-0283)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-014

```packet-json
{
  "packet_id": "W-gdb-014",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
  "touched_files": [
    {
      "path": "Sources/BridgeVTDecode/Types.swift",
      "excerpt_block": "source2"
    },
    {
      "path": "Sources/GorAVFFmpegAdapter/MediaInventory.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVFFmpegAdapter/MediaInventory.swift",
      "excerpt_block": "source1_1"
    }
  ],
  "interface": {
    "signatures": "normalize(container: [String: String], track: MediaInventory.Track) -> (StereoView?, Projection?)",
    "types": "StereoView { mono, left, right, raw-token-preserving fallback }; Projection { flat, vr180, equirect, raw-token-preserving fallback }; precedence: container side data > track metadata > absent(nil)",
    "ownership_lifetime": "strings copied; unrecognized tokens preserved typed (raw carried), never coerced",
    "caller": "MediaInventory consumers + BridgeVTDecode decode seam",
    "callee": "metadata normalization to StereoView/Projection enums (pinned below); DecodedFrame.stereoView/projection raw strings"
  },
  "test": {
    "command": "swift run stereo-projection-vector-tests && swift run media-inventory-tests && swift run active-media-inventory-tests",
    "expected": "exit 0 for all three suites. 'stereo-projection-vector-tests: 5 PASS, 0 FAIL (1 seeded negative caught)' - rows S1-S5 replay declarative fixture rows against the REAL LabStereoResolver covering the known / never-guessed (unmappable stereo-without-eye stays nil with a typed unmapped entry, never guessed) / unmappable-projection (cubemap preserved as unmapped) / absent classes and codecSEI-over-trackMetadata precedence with a typed conflict row; the flipped S6 row (guessed eye order) must be caught and printed, never counted green. media-inventory-tests and active-media-inventory-tests print their own summary lines and stay green (pre-existing suites, bytes attested inline). NOTE: earlier G0786 said no StereoView/Projection enum existed to exercise - wrong premise on my part: LabStereoResolver (GorAVPlaybackCore) already provides the normalized resolver, so the deliverable is real vector rows, not a product gap.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/GorAVFFmpegAdapter/MediaInventory.swift",
      "Sources/BridgeVTDecode/Types.swift",
      "kits/metadata-fixtures/"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/media-inventory-tests/main.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/active-media-inventory-tests/main.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/stereo-projection-vector-tests/main.swift",
        "block": "rf2"
      },
      {
        "path": "Package.swift",
        "block": "rf3"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
    "command": "swift run stereo-projection-vector-tests && swift run media-inventory-tests && swift run active-media-inventory-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T23:33:36.115051+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "0 FAIL",
    "inline_files": [
      {
        "path": "Sources/media-inventory-tests/main.swift",
        "block": "rf0",
        "sha256": "855b83002cb35e828caf0b5d6d8dd7593f20f81500a3b282bd53bb39e1aa1301"
      },
      {
        "path": "Sources/active-media-inventory-tests/main.swift",
        "block": "rf1",
        "sha256": "bfc5c047814bc3497352d41fbf9440a42e64dea7a180e87086d586a12f8bb6f9"
      },
      {
        "path": "Sources/stereo-projection-vector-tests/main.swift",
        "block": "rf2",
        "sha256": "6d8935fb79ae31b0c6963541116595584acc6f99447ea525b4f795f74c0a2140"
      },
      {
        "path": "Package.swift",
        "block": "rf3",
        "sha256": "8146c1c272dea13ab3f0c5a4a827b5ae3e14d81673a351e0892284ff7ec7784f"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "696001997add80f40e55ff57301596540d6b83625c44b55f9d68d49037bfac28",
    "last_5_lines": [
      "PASS stale revision fenced without reextract/reopen",
      "PASS close/replacement invalidates old identity, detached values remain safe",
      "PASS active audio context has actual container inventory",
      "PASS HTTP snapshots use original active context, zero additional requests",
      "ALL ACTIVE MEDIA INVENTORY CHECKS PASS (not track selection/native UI)"
    ],
    "receipt_sha256": "236b85ac0a78de412fee6ded6d4f7b67e2b3c9c90351ebe0d40c9cb917304a00"
  }
}
```

## problem (what fails for the user)
stereo/projection track metadata has no normalized parsing boundary: unknown values risk being guessed (wrong eye order shows as depth-inverted 3D), and malformed inputs have no typed path.

## reproducer
- repo: goreda/gorav @ 8786bfe3e5482a891dda15248b107e50fab52463 (branch main).
- real source: Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, 9860B) - track/container metadata surface; Sources/BridgeVTDecode/Types.swift (sha256 15d90863, 5918B) - decode-side type seam.
- real test command: swift run media-inventory-tests + swift run active-media-inventory-tests (existing Linux PASS per STATUS.md at the pin).

## expected behaviour
metadata parsing with normalized stereo/projection enums, unknown preservation (never an eye-order guess), precedence rules and typed malformed-input outcomes; the target metadata ABI is pinned below (integrator decision).

## exact call site and interface
MediaInventory's track metadata output + BridgeVTDecode Types (pinned files); normalized enums + fixtures + expected tables are the deliverable.

## pinned ABI decisions (integrator, 2026-11-15; metadata ABI now pinned)
normalized enums (integrator decision, bound to the pinned decode seam):
  public enum StereoView: Equatable, Sendable { case mono, left, right, unknown(String) }   // unknown preserves the raw token; never an eye-order guess
  public enum Projection: Equatable, Sendable { case flat, vr180, equirect, unknown(String) }
grounding at the pin: BridgeVTDecode DecodedFrame carries stereoView: String? (e.g. "mono","left","right") and projection: String? (e.g. "flat","vr180","equirect") as raw strings (Types.swift excerpt above); MediaInventory.Track carries codec/language/title/isDefault/isAttachedPicture/durationSeconds. precedence: container side data > track metadata dictionary > absence (absence = nil, never a default); malformed/unknown values land in .unknown(raw), never coerced. fixture classes: known token -> typed case; unknown token -> .unknown(token preserved); conflicting sources -> precedence rule; absent -> nil.

## behaviour that must not change
existing inventory checks stay green; unknown stays unknown (typed), never coerced.

## acceptance test (from the product repo)
fixtures replay green against the pinned surface; a guessed eye order (negative control) fails; existing suites stay green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, lines 1-58 of 210)
```swift id=source1
[product source removed 2026-12-25: 50 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, lines 60-80 of 210)
```swift id=source1_1
[product source removed 2026-12-25: 21 lines of product code; BLOCK 2536(a)]
```

### Sources/BridgeVTDecode/Types.swift (sha256 15d90863, lines 1-40 of 128)
```swift id=source2
[product source removed 2026-12-25: 39 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"container":{"stereo":"left"},"track":{},"expect":{"stereoView":"left","projection":null}},
 {"container":{"stereo":"row-interleaved-rl"},"expect":{"stereoView":{"fallbackRawPreserved":"row-interleaved-rl"}}},
 {"container":{"projection":"equirect"},"track":{"projection":"flat"},"expect":{"projection":"equirect"},"rule":"container side data wins"}]
```





```text id=rf0
[product source removed 2026-12-25: 71 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=rf2
[product source removed 2026-12-25: 61 lines of product code; BLOCK 2536(a)]
```

```text id=rf3
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2350 lines of product code; BLOCK 2536(a)]
```
