# cand-1ns-007: killed, and the reason is recorded so it is not proposed again

**Verdict: duplicate.** `SubtitleCueDelivery.swift:30` is the same guard the feed's own card `1ns-400` (`SubtitleCueProducer.sample`, packet `packets/dia-20261219-0412/1ns-325/`) already carries. Two cards on one guard would be the same change twice.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVSubtitles/SubtitleCueDelivery.swift). The feed's own `consumer_call_sites` for this line is 13.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
