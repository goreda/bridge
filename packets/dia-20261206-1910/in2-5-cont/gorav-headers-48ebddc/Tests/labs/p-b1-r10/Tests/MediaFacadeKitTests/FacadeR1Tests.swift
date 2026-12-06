import XCTest
@testable import MediaFacadeKit

/// P-B1-R1 strengthening proofs (integrator note at bridge commit a0bdf13,
/// published 2026-11-06T21:33:56Z): isolated dispatch for rows sharing names
/// (set vs mutate), exact observer tokens UInt64.max and 2^53+1, removal proof
/// using a valid typed mutation, and exact engine API tokens in the call log
/// (not Double-converted).
