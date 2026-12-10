# 1ns-221 ASS-SCALED-BORDER (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1405.

Target tree: goreda/gorav (the module file below is a gorav file, so the card is checkable against the public gorav trees). The gor-side call site, if any, is out of this card and is not verifiable from the bridge.
Source: `Sources/GorAVSubtitles/ASSParser.swift` at gorav main tip 5cb5d9a. Base export: `files/base-ASSParser.swift`, sha256 in BASE-SHA256.txt.

## Target renderer and version

Target renderer: libass, the renderer the pipeline already links (`docs/architecture/MPV-INDEPENDENCE-PLAN.md:15`, dylib list).
Recorded version: 0.17.5_1, from `archive/custody/ops/20261030/photon158-run5-41056958650/dependency-versions.txt:60` (2026-10-30). That is a measurement of that run's machine, not a build pin; the CI run's version string confirms the current one and wins if the two disagree.
Every default and every coefficient below comes from `LIBASS-QUOTE.txt` in this packet, quoted from the 0.17.5 source with file:line. If a quoted line contradicts anything written here, the quoted line wins and this card is corrected.

## Why this card exists

`ScaledBorderAndShadow` appears nowhere in the module, so nothing can say whether border and shadow geometry is scaled by the script resolution or not. libass decides that from this one field, and its default when the field is absent is in its parser, not in anyone's memory.

## What to build

1. Parse `ScaledBorderAndShadow` from the [Script Info] section (case-insensitive key, `yes`/`no` value, the same shape the parser already uses for other header keys) and carry it on the parsed document and on `SubtitleTrack.Track`, initializer defaulting to the quoted default so existing call sites compile unchanged.
2. Add one pure geometry function: given the script resolution (PlayResX/PlayResY), the frame size, the field's presence and value, and the layout resolution, return the border scale and the shadow scale as the quoted block computes them. Shadow takes the same scale as border, as the quoted block does.
3. Do not write "the default is X" anywhere without the quote line beside it. The card's own text carries the line, the code carries the constant, and they must agree.
4. A value that is neither `yes` nor `no` is reported as a typed finding and leaves the quoted default in force; it is never silently coerced.
5. No rendering, no AppKit, no CoreText in this card.

## Done means

- S1..S6 in `subtitle-ass-tests`: field absent gives the quoted default and the test cites the quote line; field `yes` scales by the script resolution; field `no` scales by the layout resolution; `YES`/`No` accepted case-insensitively; a garbage value is reported and leaves the default in force; the value survives into `Track` and the existing ASS fixtures parse identically apart from the new field.
- Run: `swift run subtitle-ass-tests`. Paste the command, the PASS/FAIL counts and the exit code.
- The Mac visual check, when it happens, only asks whether the numbers look right; it does not re-ask which rule applies.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
