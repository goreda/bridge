# 1ns-239 `PROP-mute` + `PROP-ao-mute`: the mute state as a reading, not a zeroed level

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005. Rank 1 of the round-179 M1 list.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift`, sha256 `e95c97abbc107372c6ff5228a2398338c58bc7d2b5771b9815eaa69ea68a15a5`, git blob sha1 `4b41708906135d0bc31b1c2ac97b06ed8c082626`, 9257 bytes, 206 lines, read off `FILES.tsv` in that snapshot.
- `files/base-EmbeddedVolumeState.swift` is that file byte for byte.

Two LEDGER rows in one card because they land in one function family, which is the merge rule: `PROP-mute` (mpv property mute) and `PROP-ao-mute` (mpv property ao-mute). Today the module carries `EmbeddedAudioState`, `EmbeddedVolumeOutcome`, `EmbeddedAOMuteSupport`, `isValidLevel`, `effectiveLevel` and `isSealed`, but there is no read path that reports mute as a state beside the level it remembered, and no typed refusal for a sealed state.

## What to build

In `EmbeddedVolumeState.swift`:

1. `public struct MuteReading: Equatable, Sendable` with `muted: Bool`, `rememberedLevel: Float`, `effectiveLevel: Float`, `aoMuteSupport: EmbeddedAOMuteSupport`.
2. `public enum MuteChangeRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.sealed` and `.invalidLevel(Float)`.
3. `public var muteReading: Result<MuteReading, MuteChangeRefusal>`: `.sealed` when the state is sealed, otherwise the reading above.
4. `public mutating func setMuted(_ muted: Bool) -> Result<MuteReading, MuteChangeRefusal>`: refuses `.sealed` without moving anything, and otherwise sets the flag and returns the new reading. Mute must never destroy the remembered level: unmuting restores it exactly.
5. `public var aoMuteSupport: EmbeddedAOMuteSupport`: the support case the state holds, reported as a case, never collapsed into a Bool.
6. `public func close() -> Result<EmbeddedVolumeState, MuteChangeRefusal>`: terminal, and a closed state refuses every later change with `.sealed`.

No clamping anywhere. A level that is out of range, negative or non-finite is refused at construction, which the failable `init?(level:muted:)` already does; do not add a silent repair.

## Tests

`files/MUTE-tests.swift` is a fragment with **9 top-level `check(...)` statements**, no loop around any of them, so the run must print **`ALL_CHECKS_PASS n=9`**.

   - S1 unmuted reports effective == remembered
   - S2 muted reports effective 0 with the remembered level kept
   - S3 mute is reported as a state
   - S4 unmute restores the remembered level
   - S5 level above 1.0 refused
   - S6 negative level refused
   - S7 NaN level refused
   - S8 sealed state refuses with `.sealed`
   - S9 AO mute support carried as a case

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here; it will not claim otherwise.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=9`, exit 0.
- **Base run:** the rewritten test against `files/base-EmbeddedVolumeState.swift`. Expected red: the base has no `muteReading`, no `setMuted` and no `close`, so the red names those.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the mute read path reaching the property surface, marked **NOT_RUN on macOS**.
- One README line for both rows: `PROP-mute` and `PROP-ao-mute`, the product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
