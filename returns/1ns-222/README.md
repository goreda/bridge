# 1ns-222 SUB-SHADOW-BLUR return (PROP cut, block dia-20261210-1405)

Base: files/base-SubtitleTypography.swift, sha256 1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7,
byte-verified against the packet's BASE-SHA256.txt (gorav main tip 5cb5d9a, desk read 2026-12-10 13:58 +03).

## Quote verification (EXECUTED)

Fetched https://raw.githubusercontent.com/libass/libass/0.17.5/libass/ass_render.c at tag 0.17.5 this run;
sha256 20705ef4101c09080f4d27798bf6e04cce0fa40dbebd073c9c7480ca8ab36440 - byte-identical to the packet's
LIBASS-QUOTE.txt record. All quoted ranges re-read against those bytes: 1049-1060 (blur_scale =
font_scr/layout_res; border selection), 1100-1106 (shadow_x/shadow_y = style->Shadow), 2424-2444
(quantize_blur / restore_blur), 2511-2518 (blur_radius_scale = 2/sqrt(log(256))). The sigma reading comes
from the kernel comment at 2398-2404 in the same verified file: G(x, r2) = exp(-x^2/(2*r2))/sqrt(2*pi*r2),
r = 64*radius - so the radius IS the Gaussian sigma in pixel units, and restore_blur returns r2.

## What changed (SubtitleTypography.swift only, plus the test file)

1. SubtitleTypography.blurRadiusScale = 2/sqrt(log(256)) (ass_render.c:2513), with the kernel lines cited in
   the doc comment.
2. SubtitleShadow (offsetX, offsetY, sigmaX, sigmaY) and resolveShadow(offsetX:offsetY:blur:borderScaleX:
   borderScaleY:blurScaleX:blurScaleY:layerWidth:layerHeight:) -> Result<ShadowResolution, ShadowRefusal>:
   offsets scale by the border scale; sigma = blur * blurScale * blurRadiusScale (ass_render.c:2514-2517).
3. Architect-fixed limits, both reported: sigma capped at half the layer's smaller edge, cap firing is the
   typed outcome ShadowCap.capped(requestedSigmaX:requestedSigmaY:cap:) with the uncapped values; kernel
   coverage = the layer box (at the origin; a caller with a nonzero origin adds it) expanded by three capped
   sigma per side, carried as ShadowRect (a SafeRectangle cannot hold it: its origin can go negative).
4. Non-finite input (including a finite-times-finite offset that overflows) refused .nonFiniteInput;
   non-positive scale or layer refused typed; negative blur refused .negativeBlur. No value reaches the
   rasterizer unvalidated.

## Tests (SubtitleTrackTests.swift, appended T1..T6, no existing case touched)

T1 zero shadow (identity coverage, no cap); T2 normal offset and sigma (sigma == blurRadiusScale at unit
inputs); T3 the three-sigma kernel clip; T4 the half-edge cap firing and reported, coverage on the capped
sigma; T5 non-finite refused typed (nan blur, infinite offset) plus negative blur refused; T6 the existing
typography cases are untouched.

Test base: packets/dia-20261210-1245 export of SubtitleTrackTests.swift, sha256
69b292108c6c7c1cef1ea76eb8f67cbf2c2dce7fa3631512f9e3f0986762c045 (identical across the six 12:45 packets).
The card named no test-file base; this copy is the newest bridge export and cannot be re-verified against
main 5cb5d9a from here (private). Same caveat as the product base convention.

## Call site (macOS, NOT_RUN)

The AppKit/Metal presenter call site stays a single line: the presenter passes its border/blur scales and
layer size to resolveShadow and applies the returned offsets and sigma. Written NOT_RUN (macOS only; the
call-site file is not in this card's scope and is not verifiable from the bridge).

## Collision note

in2-181 (owner in2tinct, block dia-20261210-1245) changes the same two files (shadow colour) and has already
returned. The desk sequences; this return's base is the pinned 1712349e file, and my hunks append at the end
of the enum and the end of the test main(), disjoint from a colour-type addition.

## Run

NOT_RUN: swift run subtitle-track-tests (no Swift toolchain in this lab). Prerequisite: Linux Swift 6.0.3;
goreda or in2 runs it. LEDGER rows this card serves: CONF-global-sub-shadow-offset (sub-shadow-offset=0.3)
and CONF-global-sub-blur (sub-blur=0.2), snapshots/LATEST/gorav/docs/LEDGER.tsv lines 52 and 37.

## Scan

  grep -rniE '(api[_-]?key|secret|password|token|private key)' SubtitleTypography.swift SubtitleTrackTests.swift base-SubtitleTypography.swift base-SubtitleTrackTests.swift
  (pasted below with its exit code)

No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file.

waiting on: the Linux Swift 6.0.3 run of subtitle-track-tests; since 2026-12-10 21:20 UTC.
