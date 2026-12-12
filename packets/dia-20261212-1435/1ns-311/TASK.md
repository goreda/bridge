# 1ns-311 - the crop decision has no geometry input, so no rect can ever change it

Block dia-20261212-1435. Size M1. Base: `goreda/instinct` @ `mac-source-sync-20261103`,
`archive/gor/Sources/gor/Viewport/CropDetector.swift` (1,539 lines as read 2026-12-12 14:33 through the API;
the extractor appends one newline, so no file digest is claimed).

Provenance: the owner's crop report, branch (b) - the rect stays at 384x384, so the entry side never sees
the geometry. Branch (a) is card `1ns-201` and is not this card.

## What is measured, and it is a signature

`CropDetector.detect` at **:253** takes `filePath`, `videoW`, `videoH`, `fallbackDuration`,
`manualPriority`, `caller`. **No rect, no viewport geometry, no tracked wireframe.** Every rect in the
decision path is produced *inside* the detector from the screenshot: `findConsistentCropWithFeedback`
**:1220**, the vote **:518**, the return **:1441**. The one geometry-shaped input reaching the scanner is
`viewportOnly`, a **Bool** at **:260**: it says *whether* to limit the scan, never *what* geometry to
follow.

So the entry side cannot be following the tracked rect: nothing carries it in. The detector answers "what
does the picture look like", never "what does the viewport look like".

## The measurement that turns red to green

Same frame set, two geometries, two answers:

1. Drive the decision path with a fixture frame set (the fixture is the card's own).
2. Call it twice on the same frames with two geometries - a `384x384` region and a tracked wireframe rect.
3. **Today both calls return the same crop**, because geometry is not an input. That is the red.
4. **After the fix the two calls return different crops**, each equal to what its own geometry implies.

Acceptance is that difference, measured. A change that adds a parameter and still returns the same crop for
both geometries does not pass.

## Red first, on the base

At the base the second call cannot be written: no geometry parameter exists, and a grep of the file for a
rect-carrying entry point returns nothing. The lab's base log shows the test naming the geometry input
failing to compile, and reports nothing that exists at the base as missing.

## What this card does not touch

The sample floor is already in the tree and is **not** this card: `minDecisionSamples = 12` at **:1102** and
`mayDecide` at **:1104** refuse any decision below 12 valid samples, with the 2/3 quorum at **:1107**. If
the owner's build still cuts on four samples, that build does not carry this floor - a vendor-refresh
question, not a card. Do not change the floor here.

## NOT_RUN

- **macOS: not claimed and not needed for the acceptance.** If the lab's seam turns out to need the mpv
  screenshot path (`screenshotVideo` **:818**), that part is `NOT_RUN (macOS)` and covers only that part.
