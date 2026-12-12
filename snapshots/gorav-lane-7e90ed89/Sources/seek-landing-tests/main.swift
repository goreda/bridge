// Linux harness entry point (not part of the module; the suites ride in
// SeekLandingStateMachine.swift and SeekLegDriver.swift). Exit code = failure count.
import Foundation
import GorAVPlaybackCore
exit(Int32(SeekLandingTests.run() + SeekLegDriverTests.run()))
