import Foundation
import GorAVPlaybackCore

// chrome-state-tests (P29-CHROME, DR-0019, lane c): Linux witness replaying the
// golden vectors (chrome-vectors.json, formula-derived from photon-chrome.lua
// v1.1; gor lane re-derives from the authoritative Lua) against ChromeStateModel.
// Covers the pinned scenarios: hue-EMA jitter, cut reset, dwell-confirm, hue
// outside the arc, manual cycle + pause clear, file-loaded reset, carryover
// rendezvous, tier-1 ease, HDR sentinel + nil-hue hold.

