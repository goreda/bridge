import Foundation
import GorAVSubtitles

// Standalone test runner for SubtitleTrack + SubtitleSchedule (lanes L5/L6 u2).
// Self-contained: fixtures are written to a temp directory, no external corpus
// needed. Prints ALL_CHECKS_PASS or FAILURES=<n>; exit 0/1 (CoexistTest
// convention). Run as a SEPARATE consumer module (SRTTests/ASSTests
// convention): build GorAVSubtitles with swiftc -emit-module -emit-library
// -module-name GorAVSubtitles, then compile this file against it with -I/-L.

