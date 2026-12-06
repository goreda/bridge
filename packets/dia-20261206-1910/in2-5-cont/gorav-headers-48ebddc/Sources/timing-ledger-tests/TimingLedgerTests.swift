// L1 timing/lifecycle deterministic model tests (architect delta 2026-10-25
// conditions 1,2,4,5,6 + negative mutants). Pure Swift over GorAVPlaybackCore
// with injected deterministic clocks: runs off-Mac (Linux swift 6.1.2) and on
// any Mac/CI runner. Every scenario asserts; any failure prints FAIL and the
// process exits non-zero. No wall-clock, no randomness, no I/O.
import Foundation
import GorAVPlaybackCore

