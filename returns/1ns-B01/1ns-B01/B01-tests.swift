// 1ns-B01 (CONF-global-sub-font-size) test block, to append to the typography
// target's test file at gorav main tip (the target is not on any
// bridge-readable tree; NOT_RUN with that prerequisite). Written against the
// check(_:_:) convention used by the other subtitle test targets; adapt the
// helper name if the typography target differs.
//
// F1: the row's value 30 maps to the scale 30/55 and the style's scaled size
//     is exactly 12.0 (22 * 30/55).
// F2: the mpv default 55 maps to scale 1.0 and the base size 22.0.
// F3: zero is refused as nonPositive, never clamped.
// F4: a negative value is refused as nonPositive.
// F5: NaN and infinity are refused as nonFinite.
// F6: 110 maps to scale 2.0 and size 44.0 (positive values are not clamped).

check(SubtitleTypography.configuredFontScale(30) == .success(30.0 / 55.0), "F1 mpv 30 is the fraction 30/55")
check(SubtitleTypography.scaledFontSize(configuredSize: 30) == .success(12.0), "F1b mpv 30 reaches the style as exactly 12.0")
check(SubtitleTypography.configuredFontScale(55) == .success(1.0), "F2 the mpv default is scale 1.0")
check(SubtitleTypography.scaledFontSize(configuredSize: 55) == .success(22.0), "F2b the mpv default renders at the base size")
check(SubtitleTypography.configuredFontScale(0) == .failure(.nonPositive), "F3 zero refused, never clamped")
check(SubtitleTypography.configuredFontScale(-5) == .failure(.nonPositive), "F4 negative refused, never clamped")
check(SubtitleTypography.configuredFontScale(.nan) == .failure(.nonFinite)
      && SubtitleTypography.configuredFontScale(.infinity) == .failure(.nonFinite), "F5 non-finite refused")
check(SubtitleTypography.scaledFontSize(configuredSize: 110) == .success(44.0), "F6 110 maps to 2.0x, unclamped")
