# cand-1ns-010: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `SubtitleSchedule.swift:75` has 0 call sites, and the line answers `0` for a NaN cue rather than a nil, so the gap is a zero-default rather than the nil-for-failure class this batch is mining.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVSubtitles/SubtitleSchedule.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
