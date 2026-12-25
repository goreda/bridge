# W-gdb-198z-1nstinct-01 - Audio inventory/control receipt
state: OPEN / unclaimed
lab: 1nstinct

Stable stream ID, language/title/default/current, explicit unavailable state and source-generation identity. Close the inventory/ID mapping gap without replacing existing setAudioTrack APIs.

Required acceptance: Sources/active-media-inventory-tests/main.swift and Sources/media-inventory-tests/main.swift: multiaudio, switch, no-audio, stale generation. Coordinate test edits with labB01/03; do not overwrite its path-only diffs.

This is PRODUCT work: at least one listed Sources file must change with a meaningful behavior/path change and a test. Baseline-only or test-only returns count0. The executed starter proof is a clean source-only materialization of exact pinned blobs, not a full Swift package build. Full source below is read-only input until this packet is claimed. Earliest claim wins;2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs. Preserve all existing supported behavior. Native compile queues after Linux verification; native/UI/runtime NOT_RUN unless actually executed.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-01",
  "lab": "1nstinct",
  "writer": "1nstinct",
  "code_owner": "Named lab owns only the listed production files for this packet; integrator owns host wiring and move composition",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVFFmpegAdapter/MediaInventory.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVPlaybackCore/AudioTrackPlan.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "Audio inventory/control receipt; Stable stream ID, language/title/default/current, explicit unavailable state and source-generation identity. Close the inventory/ID mapping gap without replacing existing setAudioTrack APIs.",
    "types": "Existing declarations in exact full sources below; retain public APIs",
    "ownership_lifetime": "One writer per listed source file;2h lease expires without holder commit; no gor U2/S2 host edits",
    "caller": "Sources/active-media-inventory-tests/main.swift and Sources/media-inventory-tests/main.swift: multiaudio, switch, no-audio, stale generation. Coordinate test edits with labB01/03; do not overwrite its path-only diffs.",
    "callee": "Sources/GorAVFFmpegAdapter/MediaInventory.swift, Sources/GorAVPlaybackCore/AudioTrackPlan.swift"
  },
  "scope": "product",
  "test": {
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-01.py",
    "expected": "Baseline source-pin proof exit0 only. Acceptance additionally requires a real production change plus executed semantic tests: Sources/active-media-inventory-tests/main.swift and Sources/media-inventory-tests/main.swift: multiaudio, switch, no-audio, stale generation. Coordinate test edits with labB01/03; do not overwrite its path-only diffs.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/lab-1nstinct-W-gdb-198z-1nstinct-01",
    "paths": [
      "Sources/GorAVFFmpegAdapter/MediaInventory.swift",
      "Sources/GorAVPlaybackCore/AudioTrackPlan.swift",
      "Tests/Architecture/198z/W-gdb-198z-1nstinct-01.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-01.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:45:28.322891+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "BASELINE_SOURCE_PIN_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVFFmpegAdapter/MediaInventory.swift",
        "block": "source1",
        "sha256": "bbc464766d8f2137ed023f2bee9de0a1a88cc148f828502a1e575733fe71fec2"
      },
      {
        "path": "Sources/GorAVPlaybackCore/AudioTrackPlan.swift",
        "block": "source2",
        "sha256": "24d8e9f53b044811f39268299767fad5a2bf788982133439138f5269c5678c31"
      },
      {
        "path": "Tests/Architecture/198z/W-gdb-198z-1nstinct-01.py",
        "block": "fixtures1",
        "sha256": "a341c5df9b286e1581fdd8cc9f4ade6d7e32c61f89c1d1e17399078ac8d5add5"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "4d5bff5154469f55c1b99dbb03c893a72ffced06e61177634a0be7d076d5a855",
    "last_5_lines": [
      "BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-01; baseline only, product change and semantic test still required"
    ],
    "receipt_sha256": "dff6f5d3d59e0cb1841c56978f637db3c813b14f3a4634b3af2a26328a583763"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source2
import Foundation

// R6 (arch-195l, dispatch L6): audio track selection policy + audio delay
// value semantics. Pure Swift, Linux-verifiable; the Mac wiring
// (FFmpegSoftwareAudioDecoder preferred stream, session commands) consumes
// these types. Selection is typed and loud: an explicit request that the
// container cannot honor is a typed refusal, never a silent fallback.

/// One audio track as the control layer needs it (mirrors the audio rows of
/// MediaInventory.Track without importing the FFmpeg adapter).
public struct AudioTrackInfo: Equatable, Sendable {
    /// Container stream index (avformat stream index, not an ordinal).
    public let index: Int
    public let language: String?
    public let title: String?
    public let isDefault: Bool
    public init?(index: Int, language: String?, title: String?, isDefault: Bool) {
        guard index >= 0 else { return nil }
        self.index = index; self.language = language
        self.title = title; self.isDefault = isDefault
    }
}

public enum AudioTrackSelector: Equatable, Sendable {
    /// Container default flag first, else the lowest stream index.
    case auto
    /// Exact container stream index.
    case index(Int)
    /// Exact language tag, case-insensitive (e.g. "eng", "tur").
    case language(String)
}

public enum AudioTrackRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case noAudioTracks
    case requestedIndexAbsent(Int)
    case requestedLanguageAbsent(String)
    public var description: String {
        switch self {
        case .noAudioTracks: return "noAudioTracks"
        case .requestedIndexAbsent(let i): return "requestedIndexAbsent(\(i))"
        case .requestedLanguageAbsent(let l): return "requestedLanguageAbsent(\(l))"
        }
    }
}

public enum AudioTrackPlan {
    public static func select(_ selector: AudioTrackSelector, from tracks: [AudioTrackInfo])
        -> Result<AudioTrackInfo, AudioTrackRefusal> {
        guard !tracks.isEmpty else { return .failure(.noAudioTracks) }
        switch selector {
        case .auto:
            if let d = tracks.first(where: { $0.isDefault }) { return .success(d) }
            return .success(tracks.min(by: { $0.index < $1.index })!)
        case .index(let i):
            guard i >= 0, let t = tracks.first(where: { $0.index == i }) else {
                return .failure(.requestedIndexAbsent(i))
            }
            return .success(t)
        case .language(let lang):
            let wanted = lang.lowercased()
            guard let t = tracks.first(where: { $0.language?.lowercased() == wanted }) else {
                return .failure(.requestedLanguageAbsent(lang))
            }
            return .success(t)
        }
    }
}

/// User audio delay, mpv audio-delay convention: POSITIVE delays the audio
/// relative to the video. Setting REPLACES the value; it never accumulates.
public struct AudioDelay: Equatable, Sendable {
    public static let limitSeconds = 600.0
    public let seconds: Double
    public init?(_ seconds: Double) {
        guard seconds.isFinite, abs(seconds) <= AudioDelay.limitSeconds else { return nil }
        self.seconds = seconds
    }
}

```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
assert hashlib.sha256((ROOT/'Sources/GorAVFFmpegAdapter/MediaInventory.swift').read_bytes()).hexdigest()=='bbc464766d8f2137ed023f2bee9de0a1a88cc148f828502a1e575733fe71fec2'
assert hashlib.sha256((ROOT/'Sources/GorAVPlaybackCore/AudioTrackPlan.swift').read_bytes()).hexdigest()=='24d8e9f53b044811f39268299767fad5a2bf788982133439138f5269c5678c31'
print('BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-01; baseline only, product change and semantic test still required')
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-01; baseline only, product change and semantic test still required
```

secret scan: clean
