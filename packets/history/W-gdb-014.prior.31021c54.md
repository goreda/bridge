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
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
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
    "command": "swift run media-inventory-tests && swift run active-media-inventory-tests",
    "expected": "exit 0 for both; final lines end '0 FAIL'; fixture rows assert known / raw-preserved / conflicting / absent classes; a guessed eye order fails as the negative control",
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
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run media-inventory-tests && swift run active-media-inventory-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T23:03:17.280413+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL ACTIVE MEDIA INVENTORY CHECKS PASS",
    "inline_files": [
      {
        "path": "Sources/media-inventory-tests/main.swift",
        "block": "rf0",
        "sha256": "ac93a35e5b8c924163518df6266bf2e72d722424a1c7fe185e9e00d6e63d7b9b"
      },
      {
        "path": "Sources/active-media-inventory-tests/main.swift",
        "block": "rf1",
        "sha256": "07f1206b44dacb06045f257157b343c3ee5add6205328acfa0decd1873a05580"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "a0281602e2eb05d866e2917bc29b1f9fa167435808be2fd78c0016739d239b7b",
    "last_5_lines": [
      "PASS stale revision fenced without reextract/reopen",
      "PASS close/replacement invalidates old identity, detached values remain safe",
      "PASS active audio context has actual container inventory",
      "PASS HTTP snapshots use original active context, zero additional requests",
      "ALL ACTIVE MEDIA INVENTORY CHECKS PASS (not track selection/native UI)"
    ],
    "receipt_sha256": "ef7dc6772a683e3d05c406caffd69aa2dcf8a3f77796215ac420d5fc981f2b06"
  }
}
```

## problem (what fails for the user)
stereo/projection track metadata has no normalized parsing boundary: unknown values risk being guessed (wrong eye order shows as depth-inverted 3D), and malformed inputs have no typed path.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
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

```text id=actual_run_log
[product source removed 2026-12-25: 2304 lines of product code; BLOCK 2536(a)]
```
