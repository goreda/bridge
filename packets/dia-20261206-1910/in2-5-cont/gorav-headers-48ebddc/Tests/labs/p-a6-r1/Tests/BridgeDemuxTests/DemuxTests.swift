import XCTest
@testable import BridgeDemux

/// Oracle-driven tests. Every expected value (track count, kind, codec,
/// time base, per-packet pts/dts/duration/size/order, payload SHA-256)
/// comes from the saved ffprobe 4.4.2 oracle JSON in Fixtures/; no expected
/// counts are invented in code.
