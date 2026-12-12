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

## The floor exists and the cut still happens - so the cut does not pass through the floor

`minDecisionSamples = 12` (**:1102**) and `mayDecide` (**:1104**) refuse any decision below 12 valid
samples, with the 2/3 quorum at **:1107**. **That floor is in the tree and it is in the owner's build**: the
same `CropDetector.swift` - sha256 `797a4eb1...`, blob `78e2a28a...`, 1,538 lines - is in his build at
`8a861e1f` and at the branch tip `fc5a69f0`.

So "his build lacks the floor" is not available as an explanation, and this card does not offer it. The
question the card asks instead: **the floor is there and a four-sample cut still happens, so the cut does not
pass through this floor.** One of these is true, and naming which is part of the work:

- the decision is made outside `CropDetector` (the consumer at `Controller/PPController-Crop.swift` has the
  last word on the rect the picture is cut to);
- the `interim` path reaches a decision without the floor - note that the interim closure at **:260** passes
  `mayDecide(interim: true, ...)`, which returns false, so this path would have to be bypassed elsewhere;
- a second decision path exists that this file does not gate.

**Measurement:** with the floor in place, a four-sample input must produce **no crop change**. If it does
produce one, the run names the path that produced it - by file and line - and that path is the defect.

## NOT_RUN

- **macOS: not claimed and not needed for the acceptance.** If the lab's seam turns out to need the mpv
  screenshot path (`screenshotVideo` **:818**), that part is `NOT_RUN (macOS)` and covers only that part.
