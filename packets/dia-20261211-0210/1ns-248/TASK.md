# 1ns-248 `PROP-video-params-aspect`: the frame aspect as a typed reading

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVPlaybackCore/HostTransform.swift`, sha256 `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49`, git blob sha1 `c019ff4da91bb0c6c1945665c41e7c2848be5ae8`, 4427 bytes, 80 lines.
- Row milestone: **M2**. This card builds ahead of the M1 gate on purpose; goreda widened the card definition on 2026-12-11 02:50 so an M2 row may be a card, with the milestone named in the header so a reader knows why.
- `files/base-HostTransform.swift` is that file byte for byte.

Row: `PROP-video-params-aspect`, M2. Chained on 1ns-247: same file, and it reuses 247's refusal type. Apply on top of 247's return; if the two cannot be reconciled, stop and say so.

## What to build

In `HostTransform.swift`, on top of 1ns-247:

1. `public struct FrameAspect: Equatable, Sendable` with `ratio: Double`, `width: Int`, `height: Int`: the ratio and the dimensions it came from, so a reader never has to guess which pair produced it.
2. `public func frameAspect(frameW: Int, frameH: Int) -> Result<FrameAspect, VideoGeometryRefusal>`, reusing 247's `.nonPositiveDimension(field:value:)`. A zero or negative dimension is a refusal, never an infinity or a NaN: `1920/0` must not become `+inf` and slip through as a number.

The ratio is the plain quotient, computed once, with no rounding and no clamp.

## Tests

`files/ASPECT-tests.swift` is a fragment with **6 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=6`**.

   - S1 16:9 carried with its dimensions
   - S2 4:3
   - S3 zero height refused, no infinity
   - S4 zero width refused
   - S5 negative height refused
   - S6 square is exactly 1.0

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=6`, exit 0.
- **Base run:** the rewritten test against `files/base-HostTransform.swift`. Expected red: the base has no `frameAspect` and no `FrameAspect`, so the red names them.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the property read reaching the renderer's uniform feed, marked **NOT_RUN on macOS**.
- One README line per row: `PROP-video-params-aspect`, the product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
