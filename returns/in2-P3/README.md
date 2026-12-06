# returns/in2-P3 — P3 main-thread poll diff (packet dia-20261206-1640)

One Swift file: `PollDiff.swift` — PollSnapshot / PollChange / pollDiff,
pure diff decision, Foundation only, no new imports. Tests ride inside the
file (PollDiffTests.run() -> [String] of failed checks). `main.swift` is the
Linux harness entry point only (not part of the return module).

## Grounding
- Tolerance rule for time/duration/progress kept EXACT from
  PollApplyGate.sidebarNeeded (packets/.../P3-poll-diff/Wireframe.swift
  lines 549-552, blob sha d4e9b611543eff90514fb4d118a574edbb939ed6 —
  verified against the TASK's stated sha): the rule is `last != now` on a
  synthesized-Equatable SidebarKey, i.e. exact Double equality. Any nonzero
  change fires; NaN vs NaN fires (Double !=), same as the shipped gate.
- Attached files hash-verified against the TASK: Wireframe.swift d4e9b611…,
  SidebarUI.swift 086125ab….

## Two judgment calls (flagged, both derived from the packet text)
1. torrentStopped flip -> .sidebar. The packet never names its bucket, but
   states "layout changes ONLY when bounds change by 0.5 point or more",
   and volume is its own bucket; sidebar is the only remaining bucket, and
   the field exists in PollSnapshot, so it must gate something.
2. Layout threshold is >= 0.5 ("0.5 point or more", packet wording). The
   existing SidebarUI.swift line 232 self-sync site uses strictly > 0.5 for
   frame-width sync; the packet's wording governs here. If the issuer meant
   strictly-greater, this is a one-character change.

## Scope
- EXECUTED on Swift 6.0.3 Linux x86_64, -O: 16/16 checks pass, exit 0
  (test.log): equal snapshots, time below/above tolerance, duration and
  progress changes, volume only, bounds below/at/above 0.5, torrentStopped
  flip, old nil (all three), NaN time (vs NaN and vs number), combined union.
- Mac integration (PPController poll.frame call-site wiring): NOT_RUN —
  the caller file is not attached; named prerequisite.
