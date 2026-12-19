# cand-1ns-003: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `EmbeddedCueSession.swift:68` (`guard decoders[index] != nil else { return false }`) has 0 call sites in the closure. Same wall as cand-1ns-001.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVSubtitles/EmbeddedCueSession.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
