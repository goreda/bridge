# 1ns-222 SUB-SHADOW-BLUR (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1405.

Target tree: goreda/gorav (the module file below is a gorav file, so the card is checkable against the public gorav trees). The gor-side call site, if any, is out of this card and is not verifiable from the bridge.
Source: `Sources/GorAVSubtitles/SubtitleTypography.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitleTypography.swift`, sha256 in BASE-SHA256.txt.

## Target renderer and version

Target renderer: libass, the renderer the pipeline already links (`docs/architecture/MPV-INDEPENDENCE-PLAN.md:15`, dylib list).
Recorded version: 0.17.5_1, from `archive/custody/ops/20261030/photon158-run5-41056958650/dependency-versions.txt:60` (2026-10-30). That is a measurement of that run's machine, not a build pin; the CI run's version string confirms the current one and wins if the two disagree.
Every default and every coefficient below comes from `LIBASS-QUOTE.txt` in this packet, quoted from the 0.17.5 source with file:line. If a quoted line contradicts anything written here, the quoted line wins and this card is corrected.

## Why this card exists

The typography module has no shadow or blur at all, so `sub-shadow-offset` and `sub-blur` have nowhere to land, and an unvalidated value would reach the rasterizer, which is the class the desk refuses everywhere else. The unit question is settled by the renderer, not by taste: our parameter is the Gaussian sigma, in script-resolution units, scaled by the same coefficient the border uses.

## What to build

1. A pure mapping from the ASS blur parameter to our sigma, taken from the quoted lines (`ass_render.c:2511-2518` for the scale and `2424-2444` for what the quantised value means). The mapping cites its lines in the doc comment.
2. A pure shadow value: offset X, offset Y, sigma. Offsets scale by the border scale; sigma scales by the blur coefficient the quoted block uses.
3. Two limits the architect fixed, both reported and never silent: the kernel coverage is clipped to the layer box expanded by three sigma, and sigma is capped at half the layer's smaller edge. A cap that fires is reported as a typed outcome, because a silent clamp shows a wrong value as if it were right.
4. Non-finite input is refused with a typed case; no value reaches the rasterizer unvalidated.
5. The AppKit call site stays a single line.

## Done means

- T1..T6 in the existing typography target: zero shadow; a normal offset and sigma; the three-sigma kernel clip; the half-edge cap firing and being reported; non-finite refused; the existing typography cases unchanged.
- Run: `swift run subtitle-tests` (or the typography target as declared). Paste the command, the PASS/FAIL counts and the exit code. The AppKit call site is macOS and is written NOT_RUN.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
