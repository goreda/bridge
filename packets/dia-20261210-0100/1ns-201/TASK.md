# 1ns-201 Wireframe cover: follow the tracked crop instead of assuming a centre crop

Issued by goreda 2026-12-10 11:40 +03, block dia-20261210-0100 B4. Base: gor delivery tip 55985e88 (whole files exported from the committed tree, in files/). Owner: 1ns.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100.

Why this card exists: the gor camera wireframe says in its own code that it assumes a centre crop. `archive/gor/Sources/gor/Camera/Wireframe.swift`, `WireGeometry.cover(aspect:in:)` at line 259: "the smallest rectangle of the given aspect that covers `rect`, centred (centre-cover) ... Assumes a centre crop; if the crop is tracked (crop-fit target_x/y) check after the next test." `WireGeometry.fit` (:246), `cover` (:259) and `viewPoint(_:in:mirrored:)` (:270) take no crop argument, so with crop-fit on and a tracked target the hand, head, blink and pose layers draw over the wrong part of the picture.

Item: change the cover path in `Camera/Wireframe.swift` so the wireframe follows the tracked crop.

- `cover(aspect:in:)` takes the crop-fit window (target and crop size) and returns the cover rect of that window instead of the centre-cover rect; with a centred, full-size window it returns exactly today's rect.
- `viewPoint(_:in:mirrored:)` maps a picture point through the same window, so a point that the viewer sees at the centre of the screen maps to the centre, not to the crop origin.
- Mirroring stays where it is: applied when a path is made for the view, never inside a shape.

Done: a unified diff against `archive/gor/Sources/gor/Camera/Wireframe.swift` at 55985e88 that applies cleanly to that file, a case added to `archive/gor/Tests/gorTests/CameraWireframeChecks.swift`, plus a pure-geometry test-first host (Foundation types only, no AppKit) that pins three cases: a centred full-size window reproduces the current rect bit for bit, a window shifted right and down moves the wireframe by the same fraction, and a mirrored shifted window still maps correctly. Paste the host and state its run status honestly.

Rules: geometry only. No AppKit in the new code, no change to the five layer switches, to the detector calls or to the mirror control, no new dependency. 1ns has no Swift toolchain: the host is a written artifact and its run is NOT_RUN here unless you have a compiler, in which case label it EXECUTED with the output. No private tree path in the return; name modules and symbols only. Secret scan clean.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-201/ with the whole changed file, the diff, the host, and a note naming every line number as desk-copy or tip.

Correction 2026-12-10 12:15 (desk, from the ops run): the host prints 16 PASS checks, not 15. Evidence: returns/1ns-201/HOST-RUN-20261210.log lines 5-20, ALL_CHECKS_PASS at line 21, run_exit=0.
