// CANONICAL RACE-WITNESS HARNESS (architect 80b + Main 13:37 deterministic
// inputs). ONE harness for all lanes; L9 takes the teardown subset.
// Core-executable arms run here on Linux against the REAL GorAVPlaybackCore
// (AdmissionCell, rings, receipts) - no copied logic, no mocks of the thing
// under test. MacShell-only arms (real AudioUnit callback thread, dispose)
// are scripted below as WITNESS-PLAN seams for owner-run Mac execution and
// are NEVER claimed from Linux.
// Deterministic: single-threaded scripted interleavings + bounded threaded
// conservation smokes with fake clocks; no wall time, no randomness.
import Foundation
import GorAVPlaybackCore

