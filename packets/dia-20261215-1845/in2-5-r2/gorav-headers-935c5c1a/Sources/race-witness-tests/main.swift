// CANONICAL RACE-WITNESS HARNESS (architect 80b + Main 13:37 deterministic
// inputs). ONE harness for all lanes; L9 takes the teardown subset.
// Core-executable arms run here on Linux against the REAL GorAVPlaybackCore
// (AdmissionCell, rings, receipts) - no copied logic, no mocks of the thing
// under test. MacShell-only arms (real AudioUnit callback thread, dispose)
// are scripted below as WITNESS-PLAN seams for owner-run Mac execution and
// are NEVER claimed from Linux.
// Deterministic: single-threaded scripted interleavings + bounded threaded
// conservation smokes with fake clocks; no wall time, no randomness.
// SCOPE LIMIT: this harness imports GorAVCore and GorAVPlaybackCore only. It
// never constructs MetalRenderer, so it witnesses nothing about MetalRenderer's
// lock model, and none of the concurrency warnings closed in MetalRenderer are
// covered here. Its before/after counts (main: 280 lines / 272 PASS / rc 0;
// lane: identical) make it a no-regression check for the core and playback
// layer. The MetalRenderer claim rests on the gorav-mac.yml census + receipt
// pair on target GorAVEmbeddedShell, not on this run.
