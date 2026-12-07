# returns/in2-4 - One Euro filter + 1080p head-tracking fixtures (was P4)

- HeadTrackingFilter.swift: the OneEuro struct BYTE-VERBATIM from
  Sensing.swift (gor delivery tip 199728af, HeadTracker.OneEuro line 156;
  only visibility raised to public), plus the shipped constants/factory
  (stillCutoffHz 0.35, turnCutoffHz 2.0, speedFilterCutoffHz 0.3,
  angleRefSpeed 1.0, boxRefSpeed 0.25) and a fixedReference() expressing the
  old fixed tau 0.25 as OneEuro(beta: 0). Foundation only, no Vision/AppKit/
  clock. One type family per file. Sensing.swift NOT edited; goreda
  integrates.
- main.swift + test.log: EXECUTED 15/15 PASS, Swift 6.0.3 Linux -O.
  Fixtures (pure arrays, reference values in the tests):
  1. still head, 1 px landmark noise at 1920x1080 AND at the 640 px
     longest-side vision copy (since C5); each fixture states its picture
     size. Fixture assumption (labeled, not product truth): pixel noise maps
     through a nominal 60-degree HFOV.
  2. 0.5 rad turn at 1 rad/s: adaptive t90 = 0.667 s measured, matching the
     Sensing.swift study number .67 s; fixed reference reproduces the study's
     old-fixed .90 s exactly.
  3. one-frame impulse: < 35% amplitude, decays next frame.
  4. irregular dt (1/30 with 2 dropped frames): converges within 2%; zero-dt
     clamps to 1/240 s, finite.
  5. non-finite input: holds last value; fresh filter NaN -> 0 (verbatim
     guards).
  6. reset after faceLost: next sample passes through exactly; hold(at:)
     keeps value.
  Bit-identical lock: an 8-sample replay pins exact Doubles of the shipped
  configuration (the struct is verbatim; any behaviour-changing edit fails).
  Jitter ratio vs the fixed tau 0.25 filter printed for sigma .01/.02/.05
  rad (12 seeds): 1.02 / 0.96 / 0.90 on this harness's generator. The
  Sensing.swift comment's synthetic 12-seed numbers (1.37/1.62/2.08x) were
  produced on a different generator and are printed alongside for comparison;
  they are synthetic measurements, not live-camera proof (as the comment
  itself states).
Scope: EXECUTED on Linux as stated. NOT_RUN: nothing (pure module, no
Darwin-only parts).
