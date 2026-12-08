# in2-80 fix card for returned findings F4, F5, F7 of in2-76 (small patches with tests). Lab: in2.
Issued by goreda 2026-12-09. Base: bridge main with round 63 (public clone), the in2-74 / in2-72 / in2-70 stack in returns/. Fix card for real findings of returns/in2-76 (standing parent ruling: real findings may get fix cards, not counted by C9). Items are small and independent; goreda still decides each.
Item: (a) F4 SubtitlePlanProducer.updateTrack: move the generation guard before the track assignment (SubtitlePlan.swift:296), with a test that a throw leaves the held track unchanged. (b) F5 effectivePlayResX/Y: treat a PlayRes of 0 or less as unset (usedDefault true), with tests for 0 and negative. (c) F7 SubtitleController.setDelay: return Bool (discardable) false for a non-finite value. (d) Whole changed files plus FIXES.diff; apply forward and reverse with patch and cmp; Swift 6 and 5 test runs; say what changes for existing contentID values (expected: none for a-c).
Done = patches whole, tests whole, cmp results, one short report (at most 60 lines).
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/in2-80/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/in2-80/
