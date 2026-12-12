import Foundation
import GorAVCore
import GorAVPlaybackCore

// Test doubles for 1ns-306: a source that never produces a frame, a sink that refuses every show,
// and a clock that stands still. They exist so the replacement path can be driven without a pump.

struct StubSource: FrameSource {
    func nextEvent() async -> SourceEvent { .temporarilyUnavailable }
}

struct StubSink: FrameSink {
    func show(_ frame: SourceFrame) async -> Bool { false }
    func show(_ frame: SourceFrame, admission: CancelCommit.AdmissionTicket) async -> Bool { false }
}

struct StubClock: PlaybackClock {
    func nowSeconds() -> Double { 0 }
}

