# in2-152 return: WireLogCollector wired at the gor wire log site

Bridge read 2026-12-09 23:32 UTC, tip 3eb65bcb. Card: packets/dia-20261207-1415/in2-152/TASK.md.
Tree used: gor Wireframe.swift packet attachment (sha256 094ce1e08f6c..., named in returns/in2-147), with in2-148 (face hold, Wireframe148.diff) applied first. Not the gorav d323efd5 package tree: the site is in the gor app file, a gor-tree site. Patch is for the delivery branch.
Wireframe152.diff is against (attachment + in2-148); in2-147 composes with it (dry-run EXECUTED). Wireframe.swift here is the whole patched file (sha256 5c61f4bd...; base 6cd0467c...).

## Call site
HeadTracker.publishWireframe, Wireframe.swift :1255 (attachment numbering; +~10 lines after in2-148).
- State: `private var wireLogState = WireLogCollector.State()` after meshRolesLogged (:1247).
- Producers kept as they were (5 s faceCounts throttle :1279, meshRoles change-only :1305, face-hold reason-change/leaving :1289); each now appends a candidate instead of printing (`frameWireLines`, `frameFaceLine`).
- One ordered pass at the end of publishWireframe: `WireLogCollector().collect(Frame(wire:, hand: [], eye: nil, face:), state:)`, then print the returned lines. In-frame order wire, hand, eye, face as proposed.

## EXECUTED (Linux, Swift 6.0.3)
- Patch applies on attachment+148, result byte-identical to the shipped Wireframe.swift; brace balance 0.
- harness (WireLogCollector verbatim from in2-30, driven by a distilled copy of the site's per-frame logic): TOTAL 10 fails 0. Covers wire order, quiet frames, face line on reason change, order wire before face, identical wire line dropped, leaving frame, hand rules, four-slot order.
## NOT_RUN
- macOS build of the gor app and its tests (prerequisite: a Mac; file imports AppKit/CoreMedia). The patched publishWireframe body is NOT compiled. "Linux swift build of the call-site target" is not possible: the site is macOS-only.
- Real log output.

## Judgment calls / gaps
- hand slot is empty: HandInputChoice has no caller on the bridge tree (camera-helper hand worker not on bridge, named gap from in2-147). One-line gap; when it lands it feeds `hand:`.
- eye slot is nil: EyeRectResolver log is produced on the layout path (WireEyeLayout.rects caller), not in publishWireframe; no call to resolve exists on this tree. Gap, feeds `eye:` later.
- Behaviour change to note: the collector's change-only wire rule compares against the last wire line printed, so faceCounts and meshRoles lines now dedupe against each other only when identical to the immediately preceding one (alternating A,B,A prints each). The producers' own sentries are unchanged.
- Face line: still only offered on reason change/leaving (in2-148 rule); collector never dedupes it.
- Harness defects found and fixed in my own test (clock start, frame 4 offer); not product changes.
