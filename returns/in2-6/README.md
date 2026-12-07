# returns/in2-6 - blink cadence fixtures (was P5)

- BlinkHarness.swift: BlinkEpisodeTracker + BlinkDetection + BlinkRecognizer
  BYTE-VERBATIM from Eyes.swift (gor delivery tip 199728af, lines 150-278).
  Eyes.swift NOT edited; goreda integrates.
- main.swift + test.log: EXECUTED 22/22 PASS, Swift 6.0.3 Linux -O. (t,
  ratio, closing) streams at 30 Hz, 15 Hz, 15 Hz jitter (55/80 ms
  alternating, stated), 15 Hz + one dropped frame; cases: spontaneous blink
  100/150/300 ms, double blink gaps 250/400/600 ms, long closure (abandon),
  unusable sample inside, blink straddling a dropped frame. Every pinned
  expectation is stated first in the test and derived from the stream
  arithmetic; test.log carries the full cadence x case TABLE.
- PACKET GAP (reported, not invented): the TASK names a BlinkControlDetector
  (EAR based, double-blink seek source) consuming (t, left, right) streams.
  No such type exists in the attached whole Eyes.swift (440 lines; verified
  by full-text search). Detector verdicts in the table are
  BlinkRecognizer.classify verdicts on tracker events. If BlinkControlDetector
  lives elsewhere, the (t, left, right) fixtures need its file.
Key findings (reported only; NO thresholds changed):
1. At 15 Hz every intra-episode gap is .067 s > tracker maxGapLimitS .05:
   Event.sampledWell is structurally false at 15 Hz, so Event.qualityOK can
   never fire at 15 Hz even for textbook blinks.
2. 100 ms blinks: 3 closed samples at 30 Hz vs 2 at 15 Hz (minClosedSamples
   3 unmet at 15 Hz).
3. 300 ms blink: confirmed at regular 15 Hz but POSSIBLE with 55/80 ms
   jitter: the uneven spacing stretches dMax to .405 > blinkMaxS .40. Same
   closed-sample count (5); spacing alone flips the verdict.
4. Abandon fires at dur .600 (30 Hz) vs .667 (15 Hz): the > 0.6 crossing is
   seen one sample later.
5. Dropped frame at 15 Hz: maxGap .133 exceeds tracker maxGapLimitS .05 but
   not recognizer maxConfirmedGapS .15: the two quality gates disagree.
6. Double blinks (250/400/600 ms gaps): two confirmed episodes at both
   cadences; the inter-blink gap enters neither episode's maxGapS.
Scope: EXECUTED on Linux. NOT_RUN: nothing (pure types).
