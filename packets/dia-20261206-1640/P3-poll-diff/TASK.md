# P3 main-thread poll (docs/STATE.md next item 2)

Issued 2026-12-06 by goreda for the architect block dia-20261206-1640. Public bridge only.

Product item: the player poll runs on the main thread (measured 100 percent busy, poll.frame 28-33 ms). It should skip redraws when nothing changed.
Target files (attached, complete): Wireframe.swift @ blob sha d4e9b611543eff90514fb4d118a574edbb939ed6 (contains enum PollApplyGate with SidebarKey and sidebarNeeded) and SidebarUI.swift @ blob sha 086125ab899a859cf816c101e33e37e8a0c181bf, both from goreda/instinct branch goreda/wireframe-w4-face-mesh at 31bffcce, under archive/gor/Sources/gor/. The caller is PPController.swift around the "poll.frame" block (about 4000 lines, not attached; its current use is quoted in Wireframe.swift comments and in SidebarUI.update(currentTime:duration:progress:volume:)).

Return a pure diff decision, no new imports (Foundation only):
- struct PollSnapshot: Equatable { var time: Double; var duration: Double; var progress: Double; var volume: Float; var torrentStopped: Bool; var boundsWidth: Double; var boundsHeight: Double }
- struct PollChange: OptionSet { sidebar, layout, volume }
- func pollDiff(old: PollSnapshot?, new: PollSnapshot) -> PollChange?
  nil when equal. Keep the exact tolerance rules of PollApplyGate.sidebarNeeded for time, duration and progress. layout changes only when bounds change by 0.5 point or more. old == nil returns all three.

Tests to return: function run() -> [String] of failed checks: equal snapshots, time change below and above the tolerance, volume only, bounds only, torrentStopped flip, old nil, NaN time.
Done = tests pass + no new imports. Return as one Swift file under returns/in2-P3/.
