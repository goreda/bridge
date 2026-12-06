import Foundation
import GorAVSubtitles

// Standalone test runner for the SubtitlePlan timed-plan API IMPLEMENTATION (u8r2,
// lanes L5/L6). Q1-Q5 engineering decisions LANDED per gdb's 2026-11-01
// decision as relayed via coordination (peer-attributed, unverified by us
// against an authenticated gdb record); tie rule peer-confirmed. These tests
// lock the decided behavior: content identity vs producer generation,
// findings in the identity, A->B->A regression, exhaustion refusal, typed
// answers, Q4 suppression/tie/boundary semantics, Q5 defaults, Q2 echo.
// ALL_CHECKS_PASS / FAILURES=n, exit 0/1. Run as a SEPARATE consumer module
// (SRTTests/ASSTests convention): build GorAVSubtitles with
// swiftc -emit-module -emit-library -module-name GorAVSubtitles, then compile
// this file against it with -I/-L.

