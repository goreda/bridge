import Foundation
import GorAVPlaybackCore

// hud-state-tests (P29-HUD, DR-0020, lane c): Linux witness replaying the
// golden vectors (hud-vectors.json, formula-derived from photon-hud.lua
// v2.2.17; gor lane re-derives from the authoritative LuaJIT) against
// HUDStateModel. The compared output is the exact gor-osd payload string,
// which also asserts the section-id prefix contract (a Swift click handler
// reads those prefixes, so the builders must stay byte-exact).

