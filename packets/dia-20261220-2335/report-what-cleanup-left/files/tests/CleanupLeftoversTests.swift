// SKELETON, written by the desk. The implementation fills the assertions and runs it; the desk ran nothing.
// Runs on Linux with swift test only: no Mac, no Xcode, no AppKit, no network.
//
// SCOPE: source-local, two files and two sites only - HLSVODSource.swift:74-75 and NodeSourcePreparation.swift:43.
// No other cleanup site in the tree is widened by this card. Callers and consumers are verified desk-side and are
// NOT_RUN here.
//
// The change this drives: both cleanups remove with `try?` inside a defer (HLSVODSource:75 over `created`,
// NodeSourcePreparation:43 over its one directory) and report nothing, so a removal that fails leaves a file behind
// silently. The change keeps the files it could not remove and hands them back beside the error the operation already
// raises.
//
// THE REPORT IS SCOPED TO THE OPERATION'S OWN FILES. A report that names a path this cleanup never owned is worse
// than the silent version it replaces.
//
// T1 one created file refuses removal -> the report names exactly that path and no other
// T2 a fully successful cleanup -> NO report at all (nil / absent, not an empty list a caller could read as a finding)
// T3 the Node path: the directory refuses removal -> the report names that directory, and the caller-visible error
//    contract at :23-27 is unchanged
// T4 negative control: a build that reports a path it actually removed, or that returns an empty report on a fully
//    successful run, must fail T1 or T2
//
// Place it in the existing GorAVPlaybackCore test target. Run on Linux: swift test --filter CleanupLeftoversTests

import XCTest
@testable import GorAVPlaybackCore

final class CleanupLeftoversTests: XCTestCase {
    func testT1FailingRemovalIsNamed() throws { throw XCTSkip("not implemented") }
    func testT2SuccessfulCleanupReportsNothing() throws { throw XCTSkip("not implemented") }
    func testT3NodeDirectoryRemovalIsNamed() throws { throw XCTSkip("not implemented") }
    func testT4NegativeControlOwnershipAndEmptiness() throws { throw XCTSkip("not implemented") }
}
