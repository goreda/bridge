// Linux harness entry point (not part of the module; the suite rides in
// SeekLandingStateMachine.swift). Exit code = failure count.
import Foundation
exit(Int32(SeekLandingTests.run()))
