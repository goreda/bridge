# 1ns-201 return (rebased) - Wireframe cover: follow the tracked crop

Card: packets/dia-20261210-0100/1ns-201/TASK.md at bridge bea4c9c7. Base: gor delivery tip 55985e88, the packet's own export files/archive/gor/Sources/gor/Camera/Wireframe.swift (tip-Wireframe.swift here, sha256 87931625ae1f38748d0681b43e4b096de0d8367d58c119a31db1cc2f3d2562c1).
REBASE NOTE: the round-112 return was built against the Dec-6 desk copy. The tip file differs from the desk copy elsewhere (eyes and pupils moved to the blink layer, the Delaunay mesh removed), but the geometry region is textually identical, so the round-112 hunks applied to the tip unchanged (3 hunks, offset -1 line each). The geometry itself is IDENTICAL to the round-112 return; only the base, the diff and the line numbers changed. Every line number below is a TIP line number.

## Change (Camera/Wireframe.swift, whole changed file returned; diff applies cleanly to the tip file)

- Tip :258 comment updated: the "assumes a centre crop" caveat now points at cover(aspect:in:window:) (1ns-201).
- Tip :273 new CropWindow struct (centre targetX/targetY and size width/height in picture fractions).
- Tip :287 new cover(aspect:in:window:): the cover rect of the crop-fit window; sizes beyond the visible fraction clamp to it, non-positive or non-finite sizes fall back to it, a non-finite target falls back to the centre, the target clamps so the window stays inside the picture; a centred full-size window returns today's centre-cover rect bit for bit (early return, no rescaled arithmetic).
- Tip :311 viewPoint(_:in:mirrored:) unchanged (tip :270 in the base).
- Tip :319 new viewPoint(_:aspect:in:window:mirrored:): maps through the window; the window is what the viewer sees, so in a mirrored view (1 - targetX, targetY) lands on the view centre. Mirroring stays applied when a point is made for the view, never inside a shape.
- Tip :323 and :342 both path() forms take an optional window (default nil = today's behaviour). The two cover/fit choice sites (tip :276 inside path, tip :1034 in rebuild) keep today's behaviour when no window is passed; rebuild() is not re-plumbed (geometry only, per the card).
- Untouched per the rules: the five layer switches, the detector calls, the mirror control.

## gorTests case (CameraWireframeChecks.swift, whole file returned)

New func testCropWindowCoverFollowsTheTrackedCrop at :185, next to the existing cover/fit checks: centred full-size window reproduces today's rect bit for bit; a window shifted right and down moves the wireframe by the same fraction; the window centre maps to the view centre; a mirrored shifted window still maps correctly.

## Host (main.swift, unchanged from the round-112 return)

Pure geometry, Foundation only, 15 checks; carries the geometry verbatim from the changed file (still verbatim after the rebase). Expectations re-derived independently in Python.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Swift toolchain (goreda or in2 runs it: swiftc main.swift && ./main).

## Files

- Wireframe.swift: the whole changed file (tip 55985e88 + the change).
- Wireframe201.diff: unified diff against the tip file. EXECUTED: applies cleanly (patch --dry-run against the packet's export).
- tip-Wireframe.swift: the base this diffs from (the packet's export at 55985e88).
- CameraWireframeChecks.swift: the gorTests file with the new case.
- main.swift: the host.

EXECUTED here: diff application against the tip export, anchor uniqueness, Python re-derivation of the host expectations, base sha256 of the packet export.
NOT_RUN here: the host, the gorTests case and any compile (no Swift toolchain).
