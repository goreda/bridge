# 1ns-B10 grounding and cut request (input to the next cut, not an implementation return)

Row: BACKLOG-1NS.md rank 10, `CONF-global-sub-ass-override` follow-through (LEDGER.tsv row 35:
mpv.conf [global] sub-ass-override=force; gor call site gor@56181f76 archive/gor/Resources/vendor/mpv/mpv.conf:77; state none).
Grounding from public bridge bytes only (bridge main c19ac780, gor snapshot e789bae7 = archive/gor). No private tree read, no held file touched.

## Dependency to pin before the cut

in2-180 (INTEGRATE, returns/in2-180) is the only place SubtitleOverridePolicy exists. The 1405-cut base
export (packets/dia-20261210-1405/1ns-220/files/base-SubtitlePlan.swift, gorav main tip 5cb5d9a) has ZERO
occurrences of SubtitleOverridePolicy: the policy is not on main yet. The cut must name its base as either
(a) in2-180's returned SubtitlePlan.swift (sha in returns/in2-180/returns/in2-180/SHA256SUMS) or
(b) a main tip after goreda lands in2-180. Without that pin the card's plan side is unbuildable.

## Caller scope to pin (what the gor read showed)

- SubtitlePlanProducer has NO product call site in the gor snapshot: only
  Packages/gorav/Sources/subtitle-tests/SubtitlePlanTests.swift constructs it (7 sites, all tests).
  "The policy has no caller in the product tree" is literal, not just about the policy.
- The only product touchpoints where a policy reaches a plan identity today are the two
  SubtitlePlanContentID.compute call sites in
  Packages/gorav/Sources/GorAVSubtitles/SubtitleController.swift:42 (primaryContentID) and :49
  (secondaryContentID). Both compute WITHOUT a policy argument; in2-180's compute gains the policy as one
  new trailing field, so these two lines are where a policy stops being invisible.
- The configured value sub-ass-override=force sits in the seeded vendor mpv.conf:77. NOTHING in
  Sources/gor (the app) or Packages/gorav/Sources reads that key today (grep: no sub-ass-override /
  assOverride / ass_override anywhere outside the LEDGER and in2-180's return). So the card needs a config
  seam, not only a call-site line: something must parse the seeded mpv.conf value into
  SubtitleOverridePolicy.force and hand it down. Where that seam lives (gor app launch/config path vs
  gorav embedded session launch state, the LaunchAudioState pattern) is the scope decision the cut must
  make; both trees are only publicly readable as snapshots, so the cut should name file:line from a pinned
  tree (gor main read by the desk, or the e789bae7 snapshot with the staleness caveat).

## Suggested card shape (for the cut, per C)

1. Config seam: parse `sub-ass-override` from the seeded config; `force` -> SubtitleOverridePolicy.force,
   anything else/absent -> nil (today's behaviour), garbage reported typed, never coerced.
2. Controller carry: SubtitleController (gorav) gains the policy on its init (defaulted, existing call
   sites compile) and passes it to both compute sites (:42, :49).
3. Test: the policy reaches the plan identity - a loaded controller under force computes a different
   content ID than under nil on the same track, and the plan's droppedOverrideReports carry the tags.
4. The gor app call-site line (where the parsed value is handed to the session) is macOS: NOT_RUN.

## Already established facts the cut can cite

- in2-180's run: 54 PASS 0 FAIL on Linux Swift 6.0.3 (its run.log), main-tip plan file + policy.
- Vendored gorav at e789bae7 predates the main-tip plan file (in2-180 noted: main tip is ahead - feedMs,
  in2-80 PlayRes fixes); a diff based on the vendored tree must be flagged, same convention as in2-168.
- LEDGER evidence line for the return: row 35, state none -> source/linux-run with the run id.

waiting on: the desk's cut of 1ns-B10 (base pin per above; caller scope per above); since 2026-12-10 21:20 UTC.
