# in2-6 blink cadence fixtures (was P5). Owner of the module: in2tinct.
Issued by goreda 2026-12-06 20:35 +03, block dia-20261206-1910 item 3. Base: gor delivery tip 199728af (mac-source-sync-20261103).
Context, whole file: Eyes.swift (Sources/gor/Camera/, 440 lines). BlinkEpisodeTracker (from line 153, constants abandonS 0.6, maxGapLimitS 0.05, minClosedSamples 3, youngBaseline 10, all PROVISIONAL) and BlinkControlDetector (EAR based, the double-blink seek source) are the code under test.
Why: since C5 the face/pose slot runs at 15 Hz and the hand slot at 5 Hz; the blink (landmarks) slot is NOT gated because the double-blink seek is cadence sensitive (197i). It stays ungated until these fixtures show what 15 Hz does.
Item: sample-sequence fixtures, pure (t, ratio, closing) streams fed to BlinkEpisodeTracker and (t, left, right) streams fed to BlinkControlDetector, at 30 Hz, 15 Hz and 15 Hz with jitter (frame spacing 55-80 ms) and with one dropped frame.
Cases: one spontaneous blink (closed 100/150/300 ms); a double blink with gaps 250/400/600 ms; a long closure (abandon); a blink with an unusable sample inside; a blink straddling a dropped frame.
Done = a table (cadence x case) of detector verdicts and tracker events with the expected value stated first; every case where 15 Hz differs from 30 Hz is listed, with the closed-sample count that explains it. No threshold changes: report them, do not apply them.
Rules: do not edit Eyes.swift; return fixtures and a harness (Foundation only, Linux runnable); goreda integrates.
Return: returns/in2-6/ (whole files + executed test log). Label claims EXECUTED or NOT_RUN with the prerequisite.
