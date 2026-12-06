import XCTest
@testable import MediaFacadeKit

/// One named XCTest per approved E2 row (facade-rows-e2.tsv posted at bridge commit
/// 4ae5c0d4c846696fa8c1881050f1ecbf38b0181a, published 2026-11-06T21:53:19Z; 12 rows,
/// e_step E2, sha256 ce6e3ab8bac7050ac041e6da3f2e821de8e950155c4339c44b52f3fdf1384354,
/// byte-identical to the posted block). The E2 table installs additively beside the
/// E1 table (no kind/name key conflicts; E1 rows and aliases unchanged).
/// Row-to-test mapping: ROW-MAP-E2.tsv at the package root.
