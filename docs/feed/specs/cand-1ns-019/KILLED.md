# cand-1ns-019: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `SubtitlePlan.swift:516` has 0 call sites, and the line is a lookup that returns `[]` for an absent cue - an empty list for an absent thing is the documented shape, not a folded refusal.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVSubtitles/SubtitlePlan.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
