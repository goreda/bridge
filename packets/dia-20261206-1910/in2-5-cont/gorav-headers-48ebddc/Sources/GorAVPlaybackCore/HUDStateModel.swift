import Foundation

// P29-HUD (DR-0020, lane c): photon-hud.lua v2.2.17's state/aggregation/display
// layer re-expressed as a pure Swift value-type model. Owner-pinned boundaries
// (gor structure writer, relayed 2026-11-17 00:48 +03): Foundation only; no
// mpv IPC, OSD, user-data reads, timers, menu publishing, or payload string
// decode (gor hands per-field raw wire strings in). The clock is gor's: fold
// animation steps once per explicit tick call. Warn-once is a data flag the
// model returns; real mp.msg.warn stays gor. The model is INERT until the gor
// lane's LuaJIT witness passes; photon-hud.lua stays authoritative.

/// hud_guard.num: domain-checked numeric field with hold-last-good state and
/// warn-once as a returned data flag. Empty/nil string means "no value yet"
/// and holds silently with the caller's fallback (never a corrupt warn).
