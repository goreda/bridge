import XCTest
import SubtitleLayout
@testable import SubtitleLayoutStrict

/// P-A3-R1 deterministic suite: separate-instance/cross-parse metadata
/// regression and nonfinite configuration failures. Fixed cell 10 x 20,
/// 5% safe area, viewport 384 x 288 unless noted. Expected values are the
/// hand-computed tables in EXPECTED-R1.md.
