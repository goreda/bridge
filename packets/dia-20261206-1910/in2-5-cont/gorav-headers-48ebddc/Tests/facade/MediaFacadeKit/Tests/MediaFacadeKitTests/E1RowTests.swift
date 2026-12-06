import XCTest
@testable import MediaFacadeKit

/// One named XCTest per approved E1 row (facade-rows.tsv posted at bridge commit
/// 0fe957bed27c486a58b19f5515cce7d662cabae5; 22 rows). Each test proves exact
/// forwarding of name/typed arguments and return-or-error through Facade into
/// FakeEngine; observer rows prove registration/callback/removal. Row-to-test
/// mapping: ROW-MAP.tsv at the package root.
