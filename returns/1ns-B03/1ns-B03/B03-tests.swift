// 1ns-B03 (CONF-global-sub-line-spacing) test block, to append to the
// typography target's test file at gorav main tip (not bridge-readable;
// NOT_RUN with that prerequisite). Chained on 1ns-B02's file. check(_:_:)
// convention assumed, as in B01/B02.
//
// L1: the row's value -15 is carried with its sign preserved (lineHeight 22).
// L2: the advance rule: spacing that would zero the advance is refused as
//     .overlap (lineHeight 12, spacing -12).
// L3: a deeper negative that inverts the advance is refused as .overlap
//     (lineHeight 12, spacing -15; the RULE at abstract numbers, NOT a claim
//     about the row's real-world combination: lineHeight is contracted to be
//     in the same unit as the spacing, and the caller's point-to-pixel
//     conversion is outside this module).
// L4: non-finite spacing or line height refused as .nonFinite.
// L5: a non-positive line height is refused as .nonPositiveLineHeight.
// L6: zero spacing is accepted and returned as 0.

check(SubtitleTypography.lineSpacing(configured: -15, lineHeight: 22) == .success(-15), "L1 the row's -15 keeps its sign")
check(SubtitleTypography.lineSpacing(configured: -12, lineHeight: 12) == .failure(.overlap), "L2 zero advance refused as overlap")
check(SubtitleTypography.lineSpacing(configured: -15, lineHeight: 12) == .failure(.overlap), "L3 inverted advance refused as overlap")
check(SubtitleTypography.lineSpacing(configured: .nan, lineHeight: 22) == .failure(.nonFinite)
      && SubtitleTypography.lineSpacing(configured: 1, lineHeight: .infinity) == .failure(.nonFinite), "L4 non-finite refused")
check(SubtitleTypography.lineSpacing(configured: 1, lineHeight: 0) == .failure(.nonPositiveLineHeight), "L5 non-positive line height refused")
check(SubtitleTypography.lineSpacing(configured: 0, lineHeight: 22) == .success(0), "L6 zero spacing accepted")
