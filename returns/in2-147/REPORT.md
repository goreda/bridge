# in2-147 wire HandInputChoice + EyeRectResolver (LAB: in2)

Bridge tip ac38d287, last read 2026-12-09 22:36 UTC. Card: packets/dia-20261207-1415/in2-147/TASK.md.
Trees searched: gorav d323efd5 (snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a), bridge src/, snapshots/LATEST (stale 2026-11-07) and snapshots/e789bae7 gor app trees, and every packet attachment. The gor files that carry the sites live only as packet attachments: Wireframe.swift sha256 094ce1e08f6c450e8340fd4f82b2f65af6363126cf00f733198dfa3fc5838c5d (byte-identical in all 18 packets), Pose.swift sha256 000a4779af0f (identical in all 8 packets). Gor route: patch is for the delivery branch.

## (a) EyeRectResolver (in2-27): wired

Call site: WireEyeLayout.rects, in2-25/Wireframe.swift :699 (enum WireEyeLayout; the card text says WireGeometry.rects, the enum is named WireEyeLayout in the file). This is the drift calculation the card wants replaced for committed film frames.

EXECUTED (Linux Swift 6.0.3): patch Wireframe.diff (-p1, dry-run + apply + byte-compare against the patched whole file, clean) adds:
- an optional `published: [CGRect]? = nil` parameter (Wireframe.swift patched :702-704): for a committed film frame with a non-empty published list, the published rects are returned exactly; nil or empty keeps every earlier rectangle.
- `extension EyeRectResolver.Output { var cgRects }` (patched :719), bit-for-bit Double to CGRect copy.
Harness (harness/): the verbatim WireEyeLayout enum extracted from the original and the patched attachment, plus the verbatim in2-27 EyeRectResolver.swift, compiled with swiftc -swift-version 5 and run. 7/7 PASS (harness/EYE-LOG.txt): 24-combination grid proving nil/empty/absent published equals the original on every input; both-eyes published used bit-identical (no drift, differs from the old result); published ignored when filmFrame is false; only-L gives published=false and the "[wire] eye-rect missing" log.

NOT_RUN: full Wireframe.swift macOS app build and the gor app tests (prerequisite: a Mac; the file imports AppKit/SwiftUI). The harness covers the changed enum verbatim, not the whole file.

## (b) HandInputChoice (in2-26): NAMED GAP, no patch

The call site is not on the bridge. Greps over every tree and attachment above find no "[hand]" line, no VNDetectHumanHandPoseRequest, no VNImageRequestHandler, and no 640-wide copy code. Pose.swift holds only the IPC struct (enum CameraHelperIPC :475, struct HandPose :538) and the downstream gesture feed (:894), which consumes a hand pose after the buffer choice; it is not the site. The buffer choice belongs to the hand worker in the camera helper process, which is not in any public tree on the bridge. Same class of gap as in2-143 (PPController poll site). HandInputChoice.swift is included whole for the worker patch once the file is published; the recipe is: keep per-worker HandInputChoice.State, feed it the copy and full results per frame, run the Vision request on the returned buffer, emit the returned log strings.

## Judgment calls (flagged)

1. `published` is applied only when filmFrame is true; the card scopes published rects to the film-frame message, and SBS/2D layouts are untouched.
2. Left-only case: the resolver reports published=false and the "[wire] eye-rect missing" log; the intended call is `out.published ? out.cgRects : nil`, so a missing pair keeps today's left-band layout instead of the resolver's neutral whole-frame rect. Drawing the neutral rect as a view rect looked wrong; the choice is goreda's.
3. Emitting out.log through the wire log belongs to the film-frame message handler, which is not on the bridge; the patch covers Wireframe.swift only.
4. Defaulted parameter keeps every existing caller source-compatible.

## Files

- Wireframe.swift: whole patched attachment (for the delivery branch).
- Wireframe.diff: the patch alone (-p1).
- EyeRectResolver.swift, HandInputChoice.swift: whole files, byte-identical to returns/in2-27 and returns/in2-26.
- harness/: the two verbatim enum extracts, the resolver, main.swift, EYE-LOG.txt.
