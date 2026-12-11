# 1ns-254 254 `PROP-video-params-rotate`: the presented frame's rotation as a typed value, and the extent it draws

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-1351be55/`, gorav main `1351be55f753feff8d48f8e2cdf342325b7bd616`.
- File cut from: `Sources/GorAVPlaybackCore/HostTransform.swift`, sha256 `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49`, 4427 bytes, 80 lines. The bytes are identical at the earlier pin `0c01c0c7`, so this card is cut on today's main rather than on a stale copy.
- Row milestone: **M2**. M2 rows may be cards since goreda widened the definition on 2026-12-11 02:50, and the milestone is named in the header so a reader knows why.
- `files/base-HostTransform.swift` is that file byte for byte.


Row: `PROP-video-params-rotate`, M2. One row, one card.

## What to build

In `HostTransform.swift`:

1. `public enum VideoRotationRefusal: Error, Equatable, Sendable, CustomStringConvertible` with one case, `.notAQuarterTurn(value: Int)`, carrying the value exactly as given. The description names the value and the accepted set.
2. `public struct FrameRotation: Equatable, Sendable` with `public let degrees: Int` (0, 90, 180 or 270), `public var quarterTurns: Int` (degrees / 90), `public var rotatesAxes: Bool` (true at 90 and 270), and `public init(degrees: Int)`. The initializer carries the value it is given; `frameRotation` is what enforces the invariant, so a reader cannot get a 45-degree value through the public path.
3. `public func frameRotation(_ degrees: Int) -> Result<FrameRotation, VideoRotationRefusal>`: a multiple of 90 with `abs(value) <= 360` is a rotation, normalized into `0..<360` (`-90` is `270`); anything else is `.notAQuarterTurn(value:)`. No clamp, no rounding to the nearest quarter, and no default of zero for an unreadable value.
4. `public struct RotatedExtent: Equatable, Sendable` with `public let width: Int` and `public let height: Int`, and `public func rotatedExtent(width: Int, height: Int, by rotation: FrameRotation) -> RotatedExtent`: the extent the frame occupies after the rotation, so 90 and 270 swap the axes and 0 and 180 keep them. `RotatedExtent` is a different type from the frame-size reading in `1ns-247` on purpose: this is what the rotation does to an extent, not what the frame measures.

No rendering claim anywhere: this reports a rotation and the extent it produces, it does not rotate a pixel.

## Tests

`files/ROTATE-tests.swift` is a fragment with **7 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=7`**.

   - S1 zero degrees is a rotation and changes no axis
   - S2 a quarter turn rotates the axes
   - S3 a half turn keeps the axes
   - S4 270 is carried as 270
   - S5 45 is refused and carries the value
   - S6 -90 normalizes to 270 rather than being refused
   - S7 the extent swaps at 90 and holds at 180

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=7`, exit 0.
- **Base run:** the rewritten test against `files/base-HostTransform.swift`. Expected red: the base has no `frameRotation`, no `FrameRotation`, no `VideoRotationRefusal` and no `RotatedExtent`, so the red names them.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the rotation reaching the renderer's uniform feed, marked **NOT_RUN on macOS**.
- One README line for the row: `PROP-video-params-rotate`, the product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
