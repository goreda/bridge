import XCTest
@testable import BridgeTimeMath

/// P-A4 E2: checked time-math vectors. Every expectation comes from the
/// deterministic CSV fixtures (Python big-int oracle, tools/make_vectors.py),
/// never from the implementation under test. The suite asserts typed
/// results or typed errors for every vector, exact conservation for every
/// split vector, and the presence of the two named regression vectors.
/// `swift test` and `swift test -c release` run the identical vectors;
/// agreement is recorded in TEST-LOG.txt.
