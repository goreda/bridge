// 1ns-B05 (CONF-global-sub-margin-x / CONF-global-sub-margin-y) test block,
// to append to the typography target's main-tip test file (not
// bridge-readable; same REQUEST file prerequisite as B01). Chained on
// 1ns-B04's file. check(_:_:) assumed. Screen extents are the caller's, in
// the same scaled-pixel unit as the margins (mpv manual: margins are scaled
// pixels applying to BOTH sides of an axis).

// M1: the row's own combination carries: x=100, y=5 scaled pixels against a
//     1280x720 extent leaves usable area on both axes (200 < 1280, 10 < 720).
check(SubtitleTypography.margins(configuredX: 100, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .success(SubtitleTypography.SubtitleMargins(x: 100, y: 5)), "M1 the row's pair carries against an ordinary extent")
// M2: the boundary is screen-relative and REPORTED: doubled x reaching the
//     width refuses as .noUsableAreaX, never clamped.
check(SubtitleTypography.margins(configuredX: 640, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .failure(.noUsableAreaX), "M2 2x == width is the reported boundary")
check(SubtitleTypography.margins(configuredX: 700, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .failure(.noUsableAreaX), "M2b beyond the boundary also refuses")
// M3: the y axis has the same rule.
check(SubtitleTypography.margins(configuredX: 25, configuredY: 360, screenWidth: 1280, screenHeight: 720) == .failure(.noUsableAreaY), "M3 2y == height refuses on its own axis")
// M4: non-finite inputs refuse, on any parameter.
check(SubtitleTypography.margins(configuredX: .nan, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .failure(.nonFinite), "M4a non-finite x refused")
check(SubtitleTypography.margins(configuredX: 25, configuredY: 5, screenWidth: .infinity, screenHeight: 720) == .failure(.nonFinite), "M4b non-finite extent refused")
// M5: a non-positive extent is refused before the boundary rule.
check(SubtitleTypography.margins(configuredX: 25, configuredY: 5, screenWidth: 0, screenHeight: 720) == .failure(.nonPositiveExtent), "M5 zero width refused as nonPositiveExtent")
// M6: negative margins carry (mpv accepts them; not reinterpreted here).
check(SubtitleTypography.margins(configuredX: -10, configuredY: -5, screenWidth: 1280, screenHeight: 720) == .success(SubtitleTypography.SubtitleMargins(x: -10, y: -5)), "M6 negatives carry")
