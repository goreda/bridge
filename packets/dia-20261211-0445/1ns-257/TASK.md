# 1ns-257 - PROP-audio-params: the audio output parameters as a typed reading

Block dia-20261211-0445. Module: GorAVPlaybackCore. Size M2. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

mpv exposes the live audio output parameters (format, sample rate, channel count,
channel layout) and a shell that cannot read them cannot tell a stereo float path from
a 5.1 s16 one, or a 44.1k from a 48k stream. gorav's core carries
`AudioOutputDevice` and `AudioOutputDeviceTransaction` - which device is playing - but
nothing that says what the stream being handed to that device actually is.

**Name check done by the desk before cutting** (this is the check that would have caught
1ns-250): `AudioOutputParams`, `AudioParamsRefusal`, `AudioChannelLayout` appear
nowhere in the 116 captured files of this pin, in GorAVPlaybackCore or GorAVSubtitles.
The card therefore introduces a new type, and it must live in a new file of its own,
not be folded into `AudioTrackPlan.swift` (track selection, a different question) and
not into `AudioOutputDeviceTransaction.swift` (device routing, also a different one).

## Required surface

New file `Sources/GorAVPlaybackCore/AudioOutputParams.swift`:

1. `public struct AudioOutputParams: Sendable, Equatable` with `public let format: String`
   (the sample format name as reported, e.g. `fltp`), `public let sampleRate: Int`,
   `public let channelCount: Int`, `public let channelLayout: String` (as reported;
   empty is a legal value and must not be derived from the channel count).
   `public init(format:sampleRate:channelCount:channelLayout:)`.
2. `public var isStereo: Bool`: `channelCount == 2`.
3. `public enum AudioParamsRefusal: Error, Equatable, Sendable, CustomStringConvertible`
   with exactly three cases: `.emptyFormat`, `.nonPositiveSampleRate(value: Int)`,
   `.nonPositiveChannelCount(value: Int)`. `description` names the field and the value.
4. `public func audioOutputParams(format: String, sampleRate: Int, channelCount: Int, channelLayout: String) -> Result<AudioOutputParams, AudioParamsRefusal>`
   - empty `format` -> `.emptyFormat`
   - `sampleRate <= 0` -> `.nonPositiveSampleRate(value:)`
   - `channelCount <= 0` -> `.nonPositiveChannelCount(value:)`
   - otherwise `.success`, carrying the layout string unchanged even when empty.
   Refuse in that order: format, then sample rate, then channel count.

No device call, no audio unit, no shell coupling. Pure function and value.

## Tests

`files/AUDIOPARAMS-tests.swift`, seven top-level `check(...)` statements (S1-S7), no loops.
The run must print `ALL_CHECKS_PASS n=7`; a zero-check green is refused.

## Base

The file does not exist at `1351be55`, so there is no base export for it. The base run
is the module as it stands and must be red with the compiler naming `AudioOutputParams`,
`AudioParamsRefusal` and `audioOutputParams`. If the base run is green, the card has
been cut against the wrong pin - stop and say so.

## Definition of done

Return the new file whole, the test fragment, the run log with `ALL_CHECKS_PASS n=7`,
and a LEDGER line. The gor call-site diff is NOT_RUN on macOS (the desk runs on macOS
and cannot build gor); say so on the card, do not fake it.
