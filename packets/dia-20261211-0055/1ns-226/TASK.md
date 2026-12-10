# 1ns-226 ScaledBorderAndShadow carry into SubtitleTrack.Track

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0055. Requested by the review lane on 2026-12-10 21:25 UTC (`returns/review-1ns-221-track-carry/CUT-221-TRACK-CARRY.md`); 1ns-221's return stands unchanged and its S6 defers the Track-survival check to this card.

Target tree: goreda/gorav. Files: `Sources/GorAVSubtitles/SubtitleTrack.swift` (base export `files/base-SubtitleTrack.swift`, sha256 in `files/BASE-SHA256.txt`, 116 lines) and its test target (`files/base-SubtitleTrackTests.swift`). The parsed field it carries comes from `files/base-ASSParser.swift` (1ns-221's return, sha256 `0b8f15e9e4f84bf856b0b519362525714cddfc933dfed571a5f604284057d3e2`).

## Sequencing, and why the base is 219's return

The base is 1ns-219's returned `SubtitleTrack.swift`, sha256 `1ea63882afa5111dd847c0da8908b9163c4332b7ff7040474991046a77d13604`, because 219 reworks `load`'s decode path and this carry's load hunk sits next to it. 219 came back red: 30 PASS, 3 FAIL (D5, D6b, D8). **Do not start before the desk posts 219's revision green on the page**; when you start, rebase on that revision's `SubtitleTrack.swift` and name its sha in your README. The chain the desk applies if it applies everything: 213 -> 214 -> 215 -> 221 -> this card.

## Why this card exists

1ns-221 delivered the parse (`ASSParser.Document.scaledBorderAndShadow` at `ASSParser.swift:88`, defaulted and parsed at `:111`, `:133-134`), the field on the document, and the geometry function `borderAndShadowScale(...)` at `:379`. The value does not survive the step into the product's `Track`: `SubtitleTrack.Track` (`SubtitleTrack.swift:19-42`) carries format, cues, styles, unsupportedOverrides, skippedStyles, playResX, playResY and nothing else. So a file with `ScaledBorderAndShadow: no` loses that fact at load and the renderer can never see it. That is the row's remaining half.

## What to build

1. `SubtitleTrack.Track` gains `public let scaledBorderAndShadow: Bool` beside `playResX`/`playResY` (`:30-31`), its doc comment carrying the `ass.c:814-821` quote for the `yes` default.
2. The memberwise `init` (`:33-42`) gains `scaledBorderAndShadow: Bool = true`, the quoted default, so every existing call site compiles unchanged; assign it beside `:41-42`.
3. `load(path:)`: the ASS branch (`:112-114`) passes `scaledBorderAndShadow: doc.scaledBorderAndShadow`. The SRT and VTT branches (`:105`, `:109`) pass nothing and take the default, the same pattern as the nil `playResX`/`playResY` there.

## Done means

- C1: an ASS file with `ScaledBorderAndShadow: no` loads to a `Track` whose `scaledBorderAndShadow` is `false`.
- C2: field absent loads to `true`, with the quoted default cited in the test message.
- C3: an SRT file loads to `true`, and an unparsable value loads to `true` with the finding still carried through the loader in `skippedStyles` (assert it survives the trip, not only that it exists on the document).
- C4: the existing track tests still pass on the same build, and 221's S1-S6 still pass on the same build; state that both were run.
- Tests appended at the tail of the existing runner's `main()`, following the file's `check(_:_:)` shape. Three appends are in flight on this test file (1ns-222's T1-T6, in2-181's shadow colour, this card); merge is mechanical, and you pin the base you started from.
- Run: per `packets/dia-20261211-0040/RUN-COMMAND.md`, with the command, PASS/FAIL counts and exit code pasted. A base run on the untouched file comes first: the C1 test must fail on the base, or it proves nothing.

LIGHT: no macOS run. LEDGER: no new row; this completes the carry half of 221's PROP scope, and the README says so in one line.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted. No credentials, no user data, no licensed fonts, no private source, no private tree paths.

Return the whole changed `SubtitleTrack.swift`, the whole `SubtitleTrackTests.swift`, the base exports you started from, and a README with the run line and the rebased base sha.

## Run command

See `packets/dia-20261211-0040/RUN-COMMAND.md`: module `GorAVSubtitles` built alone, the card's test file compiled with `-parse-as-library -I -L -lGorAVSubtitles` as a standalone `@main` runner, `ALL_CHECKS_PASS` and exit 0 on success, `FAILURES=n` and exit 1 otherwise.

waiting on: 1ns-219's revision green (its D5/D6b/D8 failures) before the start; cut-ready 2026-12-11 00:58 UTC.
