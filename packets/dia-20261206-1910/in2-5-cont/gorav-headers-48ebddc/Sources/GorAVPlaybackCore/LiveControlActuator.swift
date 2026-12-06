import Foundation

// P29-LIVE-CONTROL (DR-0021, lane c): photon-live-control.lua (M.VERSION=1)
// re-expressed as a pure Swift value-type model, under the 198o/OHAL-QUEUE
// reconciliation: goreda owns the gor shell twin; this is the separate
// gorav-side model. No gor shell file and no photon-hud surface is touched.
// The source is a live-only gamma actuator with zero mpv API usage; the
// caller remains owner of config construction, the observation feed, and
// output rounding + setter dedupe. Foundation only, time as parameter.
// INERT until the gor lane's LuaJIT witness passes; Lua stays authoritative.

/// One observation from the live path (source: profile table fields).
