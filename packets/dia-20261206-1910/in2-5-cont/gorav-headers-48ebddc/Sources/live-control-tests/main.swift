import Foundation
import GorAVPlaybackCore

// live-control-tests (P29-LIVE-CONTROL, DR-0021, lane c): Linux witness
// replaying TWO references against LiveControlActuator:
//   1. live-control-lua-reference.json - AUTHORITATIVE: raw outputs of the
//      exact pinned photon-live-control.lua executed under real LuaJIT
//      (lua-reference/, executedLua flag honoured; NOT_RUN skips cleanly).
//   2. live-control-vectors.json - MODEL-ONLY Python replay, kept as a
//      secondary cross-check only (never presented as independent proof).
// The witness also asserts the two references agree step-for-step.

