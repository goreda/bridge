// SKELETON, written by the desk. The implementation fills the assertions and runs it; the desk ran nothing.
// Runs on Linux with swift test only: no Mac, no Xcode, no AppKit, no network.
//
// SCOPE: this card is source-local. The typed refusal and its tests are what this lane delivers. Every construction
// site, caller and consumer is verified on the desk side and is NOT_RUN here.
//
// The change this drives: GenerationFence.init() at :312 is non-throwing and its only refusal answer is the
// fatalError at :316 inside the guard at :315. The class comment at :313-314 records that choice for bring-up.
//
// T1 a refused cell allocation yields a typed, catchable refusal - the caller gets a value, the process survives
// T2 the success path is unchanged: active == 1 and fencedCount == 0 after init, advance() and setActive() behave
//    as at the base
// T3 no non-atomic fallback exists on the refusal path (the comment at :313-314 forbids one)
// T4 negative control: a build that still terminates on refusal must fail T1
//
// Place it in the existing GorAVPlaybackCore test target.
// Run on Linux: swift test --filter GenerationFenceRefusalTests

import XCTest
@testable import GorAVPlaybackCore

final class GenerationFenceRefusalTests: XCTestCase {
    func testT1RefusalIsCatchable() throws { throw XCTSkip("not implemented") }
    func testT2SuccessPathUnchanged() throws { throw XCTSkip("not implemented") }
    func testT3NoNonAtomicFallback() throws { throw XCTSkip("not implemented") }
    func testT4NegativeControlStillTerminates() throws { throw XCTSkip("not implemented") }
}
