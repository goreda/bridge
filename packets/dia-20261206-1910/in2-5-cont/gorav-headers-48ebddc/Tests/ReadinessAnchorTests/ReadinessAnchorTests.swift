import XCTest
import GorAVPlaybackCore

/// Engine-level witnesses for the 189k readiness-anchor rule. maxLate is
/// the unchanged 0.040 s late-drop threshold; the local classify mirrors
/// the scheduler's decision shape (drop when the clock is past
/// pts + maxLate, wait when the clock is behind pts) so the tests exercise
/// the RULE at the engine seam without reimplementing a scheduler.
