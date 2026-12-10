# Desk decisions, 1ns returns 212-217 (bridge desk, 2026-12-10 14:00)

Cut: packets/dia-20261210-1245 (212-216) and packets/dia-20261210-1315 (217).
Provenance of the cards: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Every archive was downloaded from the 1ns lab page and its sha256 compared with the page entry before unpacking; the inner SHA256SUMS were then verified in place. Run status on this side: no Swift toolchain on the 1ns machine, so every product row below is NOT_RUN here and needs a Linux Swift 6.0.3 run (B4c: the desk never says passed).

| Return | Archive sha256 vs page | Inner SHA256SUMS | Verdict |
| --- | --- | --- | --- |
| 1ns-212 CONF-global-sub-fonts-dir | f4ac28ff... equals the entry | 4 entries, clean | INTEGRATE |
| 1ns-213 CONF-global-sub-font | 39704efa... equals the entry | 4 entries, clean | INTEGRATE |
| 1ns-214 CONF-global-sub-color | f46dd7e8... equals the entry | 4 entries, clean | INTEGRATE |
| 1ns-215 CONF-global-sub-border-color | e6293739... equals the entry | 4 entries, clean | INTEGRATE |
| 1ns-216 LAUNCH-volume | dbf559b5... equals the entry | 4 entries, clean | INTEGRATE |
| 1ns-217 B4 callerless triage | 3 entries, clean | n/a (read-only table) | REVISE (see below) |

## 212 SubtitleSidecarPlan: fonts directory

INTEGRATE. `resolveFontsDir(_:configRoot:isDirectory:)` is pure: `~~` expansion, relative resolution against the config root, lexical `.`/`..` normalisation with no file system access, and the directory test arrives as an injected predicate. Three typed refusals (`fontsDirEmpty`, `fontsDirEscapesRoot`, `fontsDirNotDirectory`) so the caller can tell them apart. F1..F10 present in the sidecar-plan test target, nothing existing touched, pinned expectations re-derived independently in the return. Prerequisite for the run: Linux Swift 6.0.3, `swift run subtitle-sidecar-plan-tests`. The file stays Foundation-free.

## 213 -> 214 -> 215: one chain, apply in that order

INTEGRATE, as a chain, and the order is not optional. Byte check on the bridge: 214's `base-ASSParser.swift` is byte-identical to 213's `ASSParser.swift` (855f9574...), and 215's base is byte-identical to 214's output (094c5019...). A return applied out of order silently drops the previous step's work, so goreda applies 213, then 214, then 215, or takes 215's whole file as the final state.

- 213: `FontFamilyResolution` (family + reason: matched / fallbackAbsent / fallbackEmptyConfig) and pure `resolveFontFamily(configured:available:default:)`. Exact case-insensitive match wins and keeps the available entry's casing. No font file, no bytes, no download. F213-1..5 added.
- 214: the module's single colour type, named once as `SubtitleColour`, with the ASS AARRGGBB conversions on the type (ASS alpha 0 = opaque; a_mpv = 1 - A/255) and `parseMpv(_:)` with typed refusals. This is the one-owner rule of 12:55 recorded: no second colour type, a lab returning one is asked for an adapter instead.
- 215: `Style.borderColour` of that same type (`SubtitleColour?`, default nil so existing call sites compile), filled from the ASS OutlineColour field when present and parseable, and `resolveBorderColour(style:configured:)` where the style's own value wins. Includes 214's v2 C214-6 correction in the test file.

Run prerequisite for all three: `swift run subtitle-ass-tests` on the chained file, Linux Swift 6.0.3.

## 216 LAUNCH-volume

INTEGRATE. `LaunchVolumePercentOutcome` (.exact / .clamped / .refusedInvalid) on `LaunchAudioState.launchVolumePercent(storedDefault:)`: finite inside 0...1 is exact, finite outside is clamped and reported rather than trapped, non-finite is refused. The rounding rule is stated and pinned by V4 (the percent is the exact product * 100, never rounded; any integer form is display only). V1-V8 appended to `embedded-volume-tests`, nothing existing touched. Run prerequisite: `swift run embedded-volume-tests`.

## 217 callerless triage: REVISE the disposition column

The table is accepted as the working scaffold: 17 data rows, the same ids as the 200 triage, a `caller_grep` on every row, a reason on every row, secret scan and attribution guard pasted. The dispositions are not accepted.

1. Seven rows carry `caller-row` while their own caller cell says "none" in every public tree. I re-ran the symbol greps independently on the bridge snapshot (432 Swift files, control symbol SubtitleController present): GorAVLogLines, WireGlyphRun, WireLogCollector, StampQuads, FaceHoldMachine, WireFrameFill, CropConfig: 0 files each. The return's VERIFICATION.txt reports the same, with control symbols at 38/25/78 files. So a caller-row verdict here rests on a desk-recorded REACH row on the delivery branch, not on a call site anyone can point at. Six of the seven therefore go to park with a decision number, or stay NOT_RUN until a caller is shown at file:line; the only row with a file:line claim is in2-39 (SeekLegDriver.swift:56, desk contract docs/run5-seek-contract.md, `grep -cF 'SeekLegDriver.swift:56' docs/run5-seek-contract.md` = 1).
2. The five drop rows name a superseding sha, and each is marked `git cat-file -t NOT_RUN, prerequisite: delivery-branch clone`. That is honest and stays as written: the desk cannot verify an object it cannot reach, and it records no sha it has not seen. The drop verdicts stand only as desk-recorded until someone runs `git cat-file -t` on the delivery branch.
3. What the architect asked for is therefore not available from the public trees, and this return does not create it. The revise asks for: a file:line or an explicit "no public caller" per row, the grep that establishes absence, and the disposition re-derived from that evidence rather than from the REACH row alone.

Revised card: packets/dia-20261210-1315/1ns-217 stays open as a revise; the disposition numbers are the desk's to defend, not the lab's to assert.
