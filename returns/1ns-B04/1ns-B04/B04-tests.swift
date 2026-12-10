// 1ns-B04 (CONF-global-sub-spacing) test block, to append to the typography
// target's test file at gorav main tip (not bridge-readable; NOT_RUN with
// that prerequisite). Chained on 1ns-B03's file. check(_:_:) assumed.
//
// K1: the row's value -0.25 is carried with its sign preserved.
// K2: positive values carry too (letter spacing is signed both ways).
// K3: NaN and infinity are refused as .nonFinite.
// K4: the seam is separate: letterSpacing takes no lineHeight and cannot be
//     fed through lineSpacing's overlap rule (a letter spacing of -15 is
//     still a valid value here; nothing in this seam refuses negatives).

check(SubtitleTypography.letterSpacing(configured: -0.25) == .success(-0.25), "K1 the row's -0.25 keeps its sign")
check(SubtitleTypography.letterSpacing(configured: 0.5) == .success(0.5), "K2 positive carries")
check(SubtitleTypography.letterSpacing(configured: .nan) == .failure(.nonFinite)
      && SubtitleTypography.letterSpacing(configured: .infinity) == .failure(.nonFinite), "K3 non-finite refused")
check(SubtitleTypography.letterSpacing(configured: -15) == .success(-15), "K4 negatives are valid in this seam (separate from line spacing)")
