# 1ns-309 (delta) - a dark-fraction measurement that cannot be taken says why, instead of answering nil

**Acceptance, one sentence:** a frame the adaptive look cannot measure names the condition - a zero width, a zero height, a zero stride, an overflowing row size, a stride smaller than one row, an overflowing row offset, an overflowing frame size, a buffer shorter than the frame - instead of answering the same `nil` as "not dark".

**This card is a delta, not a whole file.** `files/StereoLookProducer.delta.patch` applies to `Sources/GorAVPlaybackCore/StereoLookProducer.swift` at gorav main `4b651d8d` - `base=[product blob] lines=417`. The base copy beside it records the exact bytes the delta was cut against; it is not something to install.

```
hunks=2 removed=11 added=62 outside_region=0
```
Applied to the base with `patch -p1`, the result is byte-identical to the intended file (`sha256 fdf3940e…`); every removed line is a line of the base.

## Why this row

`StereoLookProducer.darkFraction(_:width:height:bytesPerRow:order:)` (`:384`) measures how much of a frame is dark, for the adaptive look. It answers `Float?` and collapses eight conditions into one `nil`: a zero or negative width, height or stride, a row size that overflows, a stride smaller than one row, a row offset or frame size that overflows, and a buffer shorter than the strided frame.

What the owner sees: the picture's adaptive look stops responding on frames it cannot measure, and nothing says whether the frame was degenerate, the stride was wrong, or the buffer was short - and "cannot measure" is not the same fact as "not dark", which is the one value the caller can act on.

**Wiring (rule 58):** `reachable but not wired by gor; consumer is the adaptive-look path` - no caller in the 149-file closure; `StereoLookProducer` is imported by `GorAVPlaybackCore`, which gor does import.

## Refusal -> condition

```
nonPositiveWidth(Int)          width <= 0
nonPositiveHeight(Int)         height <= 0
nonPositiveStride(Int)         bytesPerRow <= 0
widthOverflow(width:)          width * 4 overflows Int64
strideTooSmall(bytesPerRow:rowBytes:)   stride < width * 4
offsetOverflow(height:bytesPerRow:)     (height - 1) * stride overflows
sizeOverflow(height:bytesPerRow:)       rowOffset + rowBytes overflows
bufferTooShort(required:available:)     required > pixels.count
```
Seven arms are constructible from numbers; `offsetOverflow` and `sizeOverflow` need values that overflow `Int64` through `Int` inputs and are marked **not constructible on a 64-bit host** in the tests rather than faked.

## Tests

`files/DARK-tests.swift` (sha256 `9d348ccb7c2a142f34a3541ba9b621674e899e780bdd256146b5dbdb4059d27a`), **ten** checks executed, `ALL_CHECKS_PASS n=10`: a black frame measures fully dark; a white frame measures not dark; a zero width, a negative height and a zero stride are each named; a stride smaller than one row is named with both numbers; a short buffer is named with both numbers; an overflowing width is named; the optional answer is nil exactly when the named form fails over six inputs; and the eight refusals are eight different answers.

## Base check

`base=bba6e10d lines=417` - if the line count at the tip does not match, the card is not cut.
