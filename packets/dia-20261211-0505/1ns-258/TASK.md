# 1ns-258 - PROP-video-format: the reported pixel format as a reading that orders the module's own layout enum

Block dia-20261211-0505. Module: GorAVPlaybackCore. Size M2. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

mpv reports the decoded frame's pixel format as a name (`video-format`, e.g. `yuv420p`), and
a shell that cannot read it cannot tell a planar 4:2:0 frame from a packed BGRA one. gorav's
core has the layout vocabulary already - `LabCropPixelFormat` in `LabCropEngine.swift:12`,
six cases - but nothing that turns a reported name into one of them.

**This card orders the existing `LabCropPixelFormat`. Do not add a second layout enum and do
not add cases to that one**: it is the module's only pixel-layout vocabulary and the crop
engine's port is written against exactly its six cases. What is missing is the reading, not
the vocabulary.

## Required surface

New file `Sources/GorAVPlaybackCore/VideoFormatReading.swift`:

1. `public enum VideoFormatRefusal: Error, Equatable, Sendable, CustomStringConvertible` with
   exactly two cases: `.empty` and `.unknown(reported: String)`. `description` names the field
   and the value, in the same style as the module's other refusals.
2. `public func videoPixelFormat(reported: String) -> Result<LabCropPixelFormat, VideoFormatRefusal>`
   - trim surrounding whitespace, then compare case-insensitively against
     `LabCropPixelFormat.rawValue`
   - a match returns `.success(the case)`
   - an empty string, or whitespace only, returns `.failure(.empty)`
   - anything else returns `.failure(.unknown(reported: reported))`, carrying the string **as
     it was passed**, not the trimmed or lowercased copy, so a reader sees what the caller
     actually reported
   - **no nearest-case mapping.** `nv21` is refused, never returned as `nv12`; a layout the
     module cannot sample is a fact the caller must handle, not a silent substitution.

No frame data, no crop engine call, no shell coupling. Pure function and value.

## Tests

`files/VIDEOFMT-tests.swift`, seven top-level `check(...)` statements (S1-S7), no loops. The
run must print `ALL_CHECKS_PASS n=7`; a zero-check green is refused.

## Base

The file does not exist at `1351be55`, so there is no base export for it.

The base run is against the **dependency closure** of `GorAVPlaybackCore` at `1351be55`, not
against the module alone: `GorAVPlaybackCore` 99 `.swift`, `GorAVCore` 22,
`GorAVNativeProbeKit` 5, `GorAVSubtitles` 17, plus `GorAVCAtomics` (one C source, one header,
one modulemap) - **146 files**, every one sha256-checked against its blob at that commit,
snapshot commit `d99339ca`. That closure is what makes the module compile off macOS.

Against that closure the fragment is red on exactly `VideoFormatRefusal`, `videoPixelFormat`
and the missing file, and nothing else. A return that compiles and counts
`ALL_CHECKS_PASS n=7` is the receipt this card asks for. If a return compiles against a
hand-picked pair of modules and fails, that is the lab's environment, not a card defect: the
base is the closure at `1351be55`, all 146 files.

`files/SYMBOL-ABSENCE.txt` is the pre-cut check the desk ran before writing this card - zero
occurrences of the four new names, and the confirmation that `LabCropPixelFormat` is the type
being ordered.

## Definition of done

Return the new file whole, the test fragment, the run log with `ALL_CHECKS_PASS n=7`, and a
LEDGER line. The gor call-site diff is NOT_RUN on macOS (the desk runs on macOS and cannot
build gor); say so on the card, do not fake it.
