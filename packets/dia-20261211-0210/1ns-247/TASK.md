# 1ns-247 `PROP-video-params-w` + `PROP-video-params-h`: the presented frame size as a typed reading

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVPlaybackCore/HostTransform.swift`, sha256 `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49`, git blob sha1 `c019ff4da91bb0c6c1945665c41e7c2848be5ae8`, 4427 bytes, 80 lines.
- Row milestone: **M2**. This card builds ahead of the M1 gate on purpose; goreda widened the card definition on 2026-12-11 02:50 so an M2 row may be a card, with the milestone named in the header so a reader knows why.
- `files/base-HostTransform.swift` is that file byte for byte.

Rows: `PROP-video-params-w` and `PROP-video-params-h`, both M2. Two rows, one function family, one card per the merge rule.

## What to build

In `HostTransform.swift`:

1. `public enum VideoGeometryRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.nonPositiveDimension(field: String, value: Int)`, the field carrying the parameter name as written (`frameWidth`, `frameHeight`, `drawableWidth`, `drawableHeight`) and the value carried unchanged.
2. `public struct FrameSize: Equatable, Sendable` with `width: Int` and `height: Int`.
3. `public func frameSize(frameW: Int, frameH: Int) -> Result<FrameSize, VideoGeometryRefusal>`: the frame as presented, unchanged. A zero or negative dimension is a typed refusal naming its own field; there is no clamp and no invented maximum. The existing `effectiveVideoRect` and `effectiveVideoGeometry` keep their signatures and their `nil` returns; this is an additional reading, not a replacement.

No rendering claim anywhere: this reports dimensions, it does not scale anything.

## Tests

`files/FRAMESIZE-tests.swift` is a fragment with **7 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=7`**.

   - S1 1920x1080 carried
   - S2 zero width refused by field name
   - S3 zero height refused by field name
   - S4 negative width refused, not clamped
   - S5 refusal carries the value
   - S6 1x1 is a frame
   - S7 no invented maximum

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=7`, exit 0.
- **Base run:** the rewritten test against `files/base-HostTransform.swift`. Expected red: the base has no `frameSize`, no `FrameSize` and no `VideoGeometryRefusal`, so the red names them.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the property read reaching the renderer's uniform feed, marked **NOT_RUN on macOS**.
- One README line per row: `PROP-video-params-w` and `PROP-video-params-h`, the product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
