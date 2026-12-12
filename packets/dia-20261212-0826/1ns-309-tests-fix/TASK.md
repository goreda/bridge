card=5  base=none  sites=0  tree=41d94775  revision=r4  status=test-fix-only

# Card 5 r4: the test bound to the real type (`StereoTitleStat`), no product delta

309 is already landed. The card and its test named `StereoLookProducer.darkFractionOutcome`, but the function
lives on `public enum StereoTitleStat` (`StereoLookProducer.swift:411`), and `DarkFractionRefusal` is nested
there too. Corrections, all in the test file:

- `StereoLookProducer.darkFractionOutcome` -> `StereoTitleStat.darkFractionOutcome`
- `StereoLookProducer.darkFraction` -> `StereoTitleStat.darkFraction`
- `StereoLookProducer.DarkFractionRefusal` -> `StereoTitleStat.DarkFractionRefusal`

Measured against the patched module (Swift 6.2.1): **ALL_CHECKS_PASS n=10**.
