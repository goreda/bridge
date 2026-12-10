# 1ns-240 `PROP-audio`: the current audio track as a selection record

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005. Rank 2 of the round-179 M1 list.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVPlaybackCore/AudioTrackPlan.swift`, sha256 `f8b7d8d18e3e81ffcb36245a2472f4f82bb8d765e98dc21c330339b1740bd380`, git blob sha1 `c2514bbcd9a73221c913c03b9e37453e2e265ce2`, 5035 bytes, 111 lines.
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
