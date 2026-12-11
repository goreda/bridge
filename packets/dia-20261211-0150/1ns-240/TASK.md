# 1ns-240 `PROP-audio`: the current audio track as a selection record

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005. Rank 2 of the round-179 M1 list.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-1351be55-modules/`, gorav main `1351be55f753feff8d48f8e2cdf342325b7bd616` (re-cut in round 217; the earlier pin `0c01c0c7` is withdrawn).
- File cut from: `Sources/GorAVPlaybackCore/AudioTrackPlan.swift` at `1351be55`, sha256 `e4ceeb19b533185ad63507bcc0b9d3bc58edddfeebbb54722f8cc87c63f22dc3`, 6,648 bytes, 143 lines.
- `files/base-AudioTrackPlan.swift` is that file byte for byte.

`AudioTrackPlan.select(_:from:)` already exists with typed refusals. The row is not a new selection policy: it is the read path that reports which track is current and which selector produced it, which is what an mpv `audio` property read has to answer.

## What to build

In `AudioTrackPlan.swift`:

1. `public struct AudioTrackSelection: Equatable, Sendable` with `track: AudioTrackInfo` and `selector: AudioTrackSelector`.
2. `public static func current(from tracks: [AudioTrackInfo], selected: AudioTrackSelector) -> Result<AudioTrackSelection, AudioTrackRefusal>`, which resolves through the existing `select(_:from:)` and returns the pair. Do not reimplement selection: the refusals must come from `select` so the two paths cannot disagree. A duplicated index is refused before any pick, as `select` already does.

## Tests

`files/AUDIO-tests.swift` is a fragment with **7 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=7`**.

   - S1 auto reports the track and the selector
   - S2 empty inventory refuses with `noAudioTracks`
   - S3 index pick reports its track
   - S4 absent index refused by name
   - S5 language pick is case-insensitive
   - S6 absent language refused by name
   - S7 duplicate index refused before the pick

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=7`, exit 0.
- **Base run:** the rewritten test against `files/base-AudioTrackPlan.swift`. Expected red: no `current(from:selected:)` and no `AudioTrackSelection` in the base, so the red names them.
- State the sha256 of every file in the module glob in both runs, and paste both outputs and exit codes.
- gor call-site diff for the `audio` property read, marked **NOT_RUN on macOS**.
- One README line for `PROP-audio`: row id, product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.

## Re-cut on 1351be55, round 217: the product file is in the packet

The first cut was pinned at `0c01c0c7`, and main has since added 32 lines to this exact file (the CONF-global-slang `preferences(configured:)` and `LanguagePreferenceRefusal`). Swapping the returned file onto today's main would have deleted 11 lines of that work, so the card is re-cut rather than landed.

`files/AudioTrackPlan.swift` sha256 `59a3f0a95268041c97f1d693c3471eaa5696d3c3475d88bc51a21a22ef61edba` (7,698 bytes, 164 lines) is the `1351be55` file with the return's two additions and nothing removed: `AudioTrackSelection` (the record carrying `track` and `selector`) and `current(from:selected:)`, which resolves through `select(_:from:)` so the read path and the write path cannot disagree. Verified here as a diff against the `1351be55` bytes: 21 lines added, 0 removed.

The run for this card is the existing counting runner `returns/1ns-240/ret240/AUDIO-tests.swift` against this product file, `ALL_CHECKS_PASS n=7`, exit 0. The base run is against `files/base-AudioTrackPlan.swift` as before, red naming the absent `current`.
