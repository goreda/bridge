// SKELETON, written by the desk. The implementation fills the assertions and runs it; the desk ran nothing.
// Runs on Linux with swift test only: no Mac, no Xcode, no AppKit, no network.
//
// SCOPE: this card is source-local. The state machine and these tests are what this lane delivers. Every caller,
// construction site and consumer is verified on the desk side and is NOT_RUN here.
//
// The change this drives: LabHLSPlaylist sets state = "failed" at :327 after maxFailures, clears the counter at :308
// on the next successful update and returns segments at :311, but revives state to "playing" only from "init" or
// "reconnecting" at :309 - so a playlist that serves segments still reads "failed".
//
// T1 after the failure threshold, a successful non-empty update returns segments AND leaves state "playing"
// T2 an empty or ended refresh keeps the documented answers: "ended" when ended and empty (:310), and no segments
// T3 the retry ladder (:325-330) is unchanged: below the threshold state is "reconnecting" and the delay is the
//    same geometric sequence as at the base
// T4 negative control: a build that leaves the revival set as {init, reconnecting} must fail T1
//
// Place it in the existing GorAVPlaybackCore test target. Run on Linux: swift test --filter LabHLSPlaylistStateTests

import XCTest
@testable import GorAVPlaybackCore

final class LabHLSPlaylistStateTests: XCTestCase {
    func testT1SuccessfulRefreshLeavesFailed() throws { throw XCTSkip("not implemented") }
    func testT2EmptyRefreshKeepsDocumentedAnswer() throws { throw XCTSkip("not implemented") }
    func testT3RetryLadderUnchanged() throws { throw XCTSkip("not implemented") }
    func testT4NegativeControlRevivalSetUnchanged() throws { throw XCTSkip("not implemented") }
}
