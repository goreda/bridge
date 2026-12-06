import Foundation
import GorAVPlaybackCore

// Replays kits/clock-scenarios/scenarios.json against the production AVSyncDecider.
// Virtual clock only: every tick carries its own pts/now; no sleeps, no wall reads.
// Negative control: --perturb-drift-ms N shifts every tick's `now` by N ms and MUST produce FAIL rows.
