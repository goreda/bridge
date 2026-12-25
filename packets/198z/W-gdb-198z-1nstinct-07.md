# W-gdb-198z-1nstinct-07 - Typed unsupported-control contract
state: OPEN / unclaimed
lab: 1nstinct

Distinct typed tokens/outcomes for frame step, chapter, speed, loops, playlist, camera/VR/stereo depth, shader/Lua. Refusal has no side effects. Preserve existing supported operations.

Required acceptance: Sources/controlbus-tests/main.swift and Tests/PlayerControlPlaneTests/PlayerControlPlaneTests.swift: refusal token and state unchanged for each unsupported family.

This is PRODUCT work: at least one listed Sources file must change with a meaningful behavior/path change and a test. Baseline-only or test-only returns count0. The executed starter proof is a clean source-only materialization of exact pinned blobs, not a full Swift package build. Full source below is read-only input until this packet is claimed. Earliest claim wins;2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs. Preserve all existing supported behavior. Native compile queues after Linux verification; native/UI/runtime NOT_RUN unless actually executed.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-07",
  "lab": "1nstinct",
  "writer": "1nstinct",
  "code_owner": "Named lab owns only the listed production files for this packet; integrator owns host wiring and move composition",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ControlBus.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVPlaybackCore/PlayerControlPlane.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "Typed unsupported-control contract; Distinct typed tokens/outcomes for frame step, chapter, speed, loops, playlist, camera/VR/stereo depth, shader/Lua. Refusal has no side effects. Preserve existing supported operations.",
    "types": "Existing declarations in exact full sources below; retain public APIs",
    "ownership_lifetime": "One writer per listed source file;2h lease expires without holder commit; no gor U2/S2 host edits",
    "caller": "Sources/controlbus-tests/main.swift and Tests/PlayerControlPlaneTests/PlayerControlPlaneTests.swift: refusal token and state unchanged for each unsupported family.",
    "callee": "Sources/GorAVPlaybackCore/ControlBus.swift, Sources/GorAVPlaybackCore/PlayerControlPlane.swift"
  },
  "scope": "product",
  "test": {
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py",
    "expected": "Baseline source-pin proof exit0 only. Acceptance additionally requires a real production change plus executed semantic tests: Sources/controlbus-tests/main.swift and Tests/PlayerControlPlaneTests/PlayerControlPlaneTests.swift: refusal token and state unchanged for each unsupported family.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/lab-1nstinct-W-gdb-198z-1nstinct-07",
    "paths": [
      "Sources/GorAVPlaybackCore/ControlBus.swift",
      "Sources/GorAVPlaybackCore/PlayerControlPlane.swift",
      "Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:45:28.448483+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "BASELINE_SOURCE_PIN_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ControlBus.swift",
        "block": "source1",
        "sha256": "eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3"
      },
      {
        "path": "Sources/GorAVPlaybackCore/PlayerControlPlane.swift",
        "block": "source2",
        "sha256": "39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2"
      },
      {
        "path": "Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py",
        "block": "fixtures1",
        "sha256": "1e6f8e77abe02d61ca4e5687c98c5384bc530019ffe95929a58d062502e37aae"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "e6aaf40a84c34f6988b833ed9586c57b9e50dd61cb3097526c91364bf9c28433",
    "last_5_lines": [
      "BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-07; baseline only, product change and semantic test still required"
    ],
    "receipt_sha256": "772e740729c41432a92f3f602e849f6c7c73f9f365a19b72b3556edcd5f5fc88"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source2
// PlayerControlPlane (block 168 m3, L7/L8 factory gap, trunk hook L1/C1) - candidate r3.
// PURE CORE: no AppKit/Metal/CoreAudio imports - compiles and unit-tests on Linux
// (GorAVPlaybackCore target is glob-sourced; tests live in Tests/PlayerControlPlaneTests).
// The Mac session (GorAVEmbeddedSession) and any facade arbitrate through this ONE
// plane, so an illegal transition is refused typed in exactly one place.
// r3 (review finding): seek PRESERVES its origin state - a seek begun from paused
// resolves back to paused on BOTH committed and refused outcomes, never silently
// resumes playback.
import Foundation

/// Monotonic player lifecycle. rawValue order is NOT the transition order;
/// legality is defined only by PlayerControlPlane.allows.
public enum PlayerLifecycleState: String, Sendable, Equatable, CaseIterable {
    case idle, loading, ready, playing, paused, seeking, closing, closed, failed
}

/// Host-callable controls. `fail` is the typed-error ingress from any leg
/// (decoder, sink, pump); it is legal from EVERY non-terminal state.
public enum PlayerControl: String, Sendable, Equatable, CaseIterable {
    case beginLoad, loadReady, loadFailed
    case play, pause, resume
    case beginSeek, seekCommitted, seekRefused, seekRequiresClose
    case close, closed, fail
}

public enum PlayerControlRefusal: Error, Sendable, Equatable {
    case illegalTransition(from: PlayerLifecycleState, control: PlayerControl)
    case terminal(PlayerLifecycleState)
}

/// Pure arbitration plane. Value type: the session owns exactly one instance and
/// applies transitions under its own isolation; there is no hidden shared state.
public struct PlayerControlPlane: Sendable, Equatable {
    public private(set) var state: PlayerLifecycleState = .idle
    /// Monotonic generation: advances on EVERY accepted transition. Consumers
    /// fence stale receipts by generation; a refused control never advances it.
    public private(set) var generation: UInt64 = 0
    /// The state a seek began from (.playing or .paused); nil when not seeking.
    /// Preserved so a resolved seek returns to its TRUE origin (r3 finding).
    public private(set) var seekOrigin: PlayerLifecycleState? = nil
    public init() {}

    /// The ONE transition table (origin-agnostic part). Seek resolution is
    /// handled in apply because it depends on the recorded origin.
    /// Terminal states: closed, failed. Re-entrant beginSeek while seeking is
    /// ILLEGAL: a second seek must wait for the first to resolve.
    public static func allows(_ from: PlayerLifecycleState, _ control: PlayerControl) -> PlayerLifecycleState? {
        switch (from, control) {
        case (.idle, .beginLoad): return .loading
        case (.loading, .loadReady): return .ready
        case (.loading, .loadFailed): return .failed
        case (.ready, .play): return .playing
        case (.playing, .pause): return .paused
        case (.paused, .resume): return .playing
        case (.playing, .beginSeek), (.paused, .beginSeek): return .seeking
        case (.seeking, .seekRequiresClose): return .closing
        case (.ready, .close), (.playing, .close), (.paused, .close), (.seeking, .close), (.closing, .close): return .closing
        case (.closing, .closed): return .closed
        case (_, .fail): return from == .closed || from == .failed ? nil : .failed
        default: return nil
        }
    }

    /// Apply a control. Returns the new state on success; refused transitions
    /// leave state, origin AND generation untouched (fail-closed, observable).
    @discardableResult
    public mutating func apply(_ control: PlayerControl) -> Result<PlayerLifecycleState, PlayerControlRefusal> {
        if state == .closed || state == .failed {
            return .failure(.terminal(state))
        }
        // Seek resolution returns to the RECORDED origin (paused stays paused).
        if state == .seeking, control == .seekCommitted || control == .seekRefused {
            let target = seekOrigin ?? .playing
            seekOrigin = nil
            state = target
            generation &+= 1
            return .success(target)
        }
        guard let next = PlayerControlPlane.allows(state, control) else {
            return .failure(.illegalTransition(from: state, control: control))
        }
        if control == .beginSeek { seekOrigin = state }
        if next == .closing || next == .closed || next == .failed { seekOrigin = nil }
        state = next
        generation &+= 1
        return .success(next)
    }

    /// True when the plane is in a state where the host may legally begin a seek.
    public var seekAllowed: Bool { state == .playing || state == .paused }
    /// True when audio should render silence, for the audio pump's shouldPause
    /// closure - pure derivation, no clock access here.
    public var audioSilenced: Bool { state == .paused || state == .seeking }
}

```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
assert hashlib.sha256((ROOT/'Sources/GorAVPlaybackCore/ControlBus.swift').read_bytes()).hexdigest()=='eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3'
assert hashlib.sha256((ROOT/'Sources/GorAVPlaybackCore/PlayerControlPlane.swift').read_bytes()).hexdigest()=='39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2'
print('BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-07; baseline only, product change and semantic test still required')
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-07; baseline only, product change and semantic test still required
```

secret scan: clean
