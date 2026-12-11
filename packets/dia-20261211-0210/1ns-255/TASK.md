# 1ns-255 255 `PROP-video-params-par`: the pixel aspect ratio as a typed reading, kept apart from the display aspect

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-1351be55/`, gorav main `1351be55f753feff8d48f8e2cdf342325b7bd616`.
- File cut from: `Sources/GorAVPlaybackCore/HostTransform.swift`, sha256 `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49`, 4427 bytes, 80 lines. The bytes are identical at the earlier pin `0c01c0c7`, so this card is cut on today's main rather than on a stale copy.
- Row milestone: **M2**. M2 rows may be cards since goreda widened the definition on 2026-12-11 02:50, and the milestone is named in the header so a reader knows why.
- `files/base-HostTransform.swift` is that file byte for byte.


Row: `PROP-video-params-par`, M2. One row, one card.

## What to build

In `HostTransform.swift`:

1. `public enum PixelAspectRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.nonFinitePar(value: Double)` and `.nonPositivePar(value: Double)`, each carrying the value exactly as given.
2. `public struct PixelAspect: Equatable, Sendable` with `public let par: Double`, `public var isSquare: Bool` (`par == 1.0`), and `public init(par: Double)`.
3. `public func pixelAspect(_ par: Double) -> Result<PixelAspect, PixelAspectRefusal>`: a finite positive value is carried unchanged; a non-finite value is `.nonFinitePar(value:)`; a zero or negative value is `.nonPositivePar(value:)`. No clamp, no substitution of 1.0 for a bad value, and no rounding.

**This card is the pixel aspect ratio and nothing else.** It does not compute a display aspect ratio, it does not multiply the frame width by the par, and it does not touch the aspect reading that `1ns-248` carries: a par of 2.0 stays 2.0 here and is never turned into a ratio, an orientation or a corrected frame size. If a lab is tempted to fold the aspect work into this card, the card is being read wrong; the two are separate rows and separate seams on purpose.

No rendering claim anywhere: this reports a number with its refusals, it does not stretch anything.

## Tests

`files/PAR-tests.swift` is a fragment with **7 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=7`**.

   - S1 par 1.0 is carried and is square
   - S2 par 0.5 is carried unchanged and is not square
   - S3 par 2.0 is carried unchanged, not inverted
   - S4 a zero par is refused by name and carries the value
   - S5 a negative par is refused, not clamped to 1.0
   - S6 a NaN par is refused as non-finite
   - S7 an infinite par is refused as non-finite

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=7`, exit 0.
- **Base run:** the rewritten test against `files/base-HostTransform.swift`. Expected red: the base has no `pixelAspect`, no `PixelAspect` and no `PixelAspectRefusal`, so the red names them.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the par reaching the renderer's uniform feed, marked **NOT_RUN on macOS**.
- One README line for the row: `PROP-video-params-par`, the product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
