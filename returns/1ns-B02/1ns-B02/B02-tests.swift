// 1ns-B02 (CONF-global-sub-border-size) test block, to append to the
// typography target's test file at gorav main tip (not bridge-readable;
// NOT_RUN with that prerequisite). Chained on 1ns-B01's file. check(_:_:)
// convention assumed, as in B01.
//
// G1: the row's value 0.5 maps to .width(0.5).
// G2: configured 0 is reported as .none, a named case, not a zero width.
// G3: a negative value is refused as .negative, never clamped to none.
// G4: NaN and infinity are refused as .nonFinite.
// G5: .none and .width(0) are different values (the distinction is real).

check(SubtitleTypography.borderSize(configured: 0.5) == .success(.width(0.5)), "G1 the row's 0.5 maps to a width")
check(SubtitleTypography.borderSize(configured: 0) == .success(.none), "G2 zero is no border, a named case")
check(SubtitleTypography.borderSize(configured: -1) == .failure(.negative), "G3 negative refused, never clamped")
check(SubtitleTypography.borderSize(configured: .nan) == .failure(.nonFinite)
      && SubtitleTypography.borderSize(configured: .infinity) == .failure(.nonFinite), "G4 non-finite refused")
check(SubtitleTypography.BorderSize.none != SubtitleTypography.BorderSize.width(0), "G5 none differs from a zero width")
