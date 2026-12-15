// Main-thread poll diff: pure decision, Foundation only. Test-host source of the poll gate model.
// Pure diff decision, Foundation only, no new imports.
//
// Rules (grounded in the attached sources):
// - sidebar: the exact tolerance rule of PollApplyGate.sidebarNeeded
//   (Wireframe.swift @ d4e9b611, lines 549-552) is exact Double equality on
//   the SidebarKey fields time/duration/progress: `last != now`. Kept
//   exactly: ANY nonzero change fires, including NaN vs NaN (Double `!=`
//   treats NaN as unequal, so a NaN time re-fires every poll - same as the
//   shipped gate). A torrentStopped flip joins this bucket: the packet
//   states layout changes ONLY when bounds change by 0.5 point or more, and
//   volume is its own bucket, so sidebar is the only remaining bucket.
// - layout: bounds width or height changed by 0.5 point or more (packet
//   wording; note the existing SidebarUI.swift self-sync site at line 232
//   uses strictly-greater than 0.5 for frame-width sync - flagged in the
//   return note, the packet's "0.5 or more" governs here).
// - volume: exact Float equality.
// - old == nil: all three (first poll applies everything).
// r2 (in2-16, desk audit of P3): the two open decisions are parameters, NOT
// decided here. Defaults reproduce the r1 behaviour.
//   TorrentStoppedBucket: .sidebar (default, r1) or .none (a torrentStopped
//     flip alone changes nothing; the shipped gate key has no such field,
//     Wireframe.swift:550).
//   LayoutThreshold: .atLeast (default, r1: change >= 0.5 point, packet
//     wording) or .greaterThan (change > 0.5, as SidebarUI.swift:232).
// The 'below tolerance' test of r1 was a no-op comparison (identical time);
// it is renamed 'identical time is nil'.

