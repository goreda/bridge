# 1ns-251 `LAUNCH-volume`: the launch volume request as a typed reading

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift`, sha256 `e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5`, git blob sha1 `4b41708906135d0bc31b1c2ac97b06ed8c082626`, 9257 bytes, 206 lines.
- Row milestone: **M1**.
- `files/base-EmbeddedVolumeState.swift` is that file byte for byte.

Row: `LAUNCH-volume` (M1). Chained on 1ns-239, same file: apply on top of 239's return and keep its `MuteReading`, `MuteChangeRefusal`, `muteReading`, `setMuted` and `close` exactly as they came back. If the two cannot be reconciled, stop and say so. `LaunchAudioState` already exists at :191 and validates through `isValidLevel`; what is missing is the reading that says what level is in force at start.

## What to build

In `EmbeddedVolumeState.swift`, on top of 1ns-239:

1. `public struct LaunchVolumeReading: Equatable, Sendable` with `initialVolume: Float`, `initialMuted: Bool`, `effectiveAtStart: Float`.
2. `public static func launchReading(initialVolume: Float, muted: Bool) -> Result<LaunchVolumeReading, MuteChangeRefusal>`: validates through the existing `isValidLevel`, refuses `.invalidLevel(value)` carrying the value as given, and reports `effectiveAtStart` as 0 when muted and as `initialVolume` otherwise. No clamp, no rounding, and no repair of an out-of-range request.

This is a launch-time value, not the live sink state, and the type must say so in its doc comment. `LaunchAudioState` stays as it is.

## Tests

`files/LAUNCHVOL-tests.swift` is a fragment with **7 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=7`**.

   - S1 unmuted launch carries the level
   - S2 muted launch starts silent, request kept
   - S3 zero volume is valid
   - S4 1.0 is valid
   - S5 above range refused, not clamped
   - S6 negative refused
   - S7 NaN refused

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=7`, exit 0.
- **Base run:** the rewritten test against `files/base-EmbeddedVolumeState.swift`. Expected red: the base has no `launchReading` and no `LaunchVolumeReading`, so the red names them.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the property read, marked **NOT_RUN on macOS**.
- One README line for `LAUNCH-volume`: the row id, the product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
