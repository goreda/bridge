# 1ns-224 CONF-global-sub-font-size

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0005-amend B.

Target tree: goreda/gorav. File: `Sources/GorAVSubtitles/SubtitleTypography.swift`, base export in `files/base-SubtitleTypography.swift` (sha256 in `files/BASE-SHA256.txt`), 188 lines.

## Why this card exists

`SubtitleTypography.baseCueFontSize` is the literal `22.0` at line 28 and `renderedFontSize(scale:)` at line 30 returns `baseCueFontSize * scale`. There is no path for the configured `mpv.conf [global] sub-font-size=30` value to reach the rendered size at all, so the LEDGER row `CONF-global-sub-font-size` cannot be satisfied by any caller: the only input the module accepts is the scale.

## What to build

1. A configured font size enters the module as its own value, separate from `scale`, and `renderedFontSize` takes both. Keep `baseCueFontSize` as the documented default for the unset case and keep the existing scale-only result byte-identical when no configured size is present.
2. Invalid configured values are refused with a typed reason, not clamped: zero, negative, and non-finite are three distinguishable cases. A silent clamp invents a size the user did not configure.
3. The mpv `sub-font-size` unit is stated in the card's README: mpv treats it as a scaled size against its own default, and the mapping from the configured 30 to a point size must be written down, not guessed at the call site.
4. The `gor` call site is the launch argument that carries `sub-font-size`; write the one-line diff and mark it NOT_RUN on macOS if it touches AppKit.

## Done means

- Tests F224-1..F224-8 in the existing typography test target: unset falls back to 22.0 and the old scale-only result is unchanged; a configured 30 maps by the stated rule and the test names the expected number; zero, negative and non-finite each refuse with their own case; a configured value with scale 1.0 and with scale 2.0 both follow the rule.
- The LEDGER line for `CONF-global-sub-font-size` with its evidence sha, or the exact reason it cannot be filled.
- Run: `swift run subtitle-typography-tests` (or the target the package actually declares, named in the README), with the PASS/FAIL counts and exit code pasted.

LIGHT on the lab side: pure module, Linux Swift 6.0.3. A row that cannot run there is NOT_RUN with the reason, never passed.

Destination: goreda integrates on the gorav lane.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted. No credentials, no user data, no licensed fonts, no private source, no private tree paths.

Return the whole changed file, the whole test file, the base export you started from, and a README naming the run command and its output. Nothing else.

## Run command

See `packets/dia-20261211-0040/RUN-COMMAND.md`: module `GorAVSubtitles` built alone, the card's test file compiled with `-parse-as-library -I -L -lGorAVSubtitles` as a standalone `@main` runner, `ALL_CHECKS_PASS` and exit 0 on success, `FAILURES=n` and exit 1 otherwise. A base run on the untouched file comes first when the test is meant to catch a defect.
