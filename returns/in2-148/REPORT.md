# in2-148 wire FaceHoldMachine r2 (in2-34) into its call site (LAB: in2)

Bridge tip ac38d287, last read 2026-12-09 22:36 UTC. Card: packets/dia-20261207-1415/in2-148/TASK.md. Inputs: returns/in2-34 (machine), in2-47, in2-42.
Trees: gorav d323efd5 snapshot, bridge src/, both gor snapshots, and every packet attachment. The gor app route: the patches below are for the delivery branch.

## Call site (named, file:line)

- State holder: `final class HeadTracker`, packets/dia-20261206-1910/in2-4/Sensing.swift :84 (sha256 7cc733226592..., the Dec-6 packet copy; the three snapshot copies at Camera/Sensing.swift are an older November base without the hand-gesture block). State added after `wireLatest` at :726.
- Feed: `HeadTracker.publishWireframe`, in2-25/Wireframe.swift :1255 (sha256 094ce1e08f6c..., byte-identical in all 18 packets). The head-layer send at :1278 is where the held shape is drawn; the hand box is captured in the "hand" delivery branch at :1261.

## What was wired (defaults unchanged)

Sensing.diff: `faceHoldMachine` (default Config: priority [.fail, .hand, .conf], 3 good frames to leave), `faceHoldState`, the newest hand-worker box with its timestamp, and the log key. Internal, not private: the stepping extension sits in Wireframe.swift.

Wireframe148.diff: one machine step per landmark-carrying frame in publishWireframe; while holding, the head layer draws the machine's held vector rebuilt by FaceHoldWire.unflatten; the pose send below is untouched, so the head pose channels keep updating during a hold. The "[face] hold reason=<fail|hand|conf> ms=<n>" line the machine returns is printed to gor_direct.log on a reason change and on the leaving frame, not per frame. The hand-overlap input is the bounding box of the newest hand frame's joints (FaceHoldWire.handBox), passed as nil when older than WireGeometry.maxFrameAge.

FaceHoldWire.swift (new, pure, Foundation only): the flatten/unflatten pair between CameraHelperIPC.FaceLandmarks and the machine's flat [Double] shape (bit-for-bit, all 12 landmark regions in a fixed order, absent fields refused on rebuild), the head-pose channel reader, the hand joints bounding box, and the input builder (Frame.now seconds to the machine's milliseconds).

## EXECUTED (Linux Swift 6.0.3)

- harness/adapter-main.swift: 31/31 PASS (LOG.txt). Bit-identical flatten/unflatten round-trips (mixed present and absent regions, absent yaw), malformed vectors refused (short, non-finite, truncated, bad count), headPose and handBox cases, the input builder, and a scripted run through the adapter with the default machine: 5 tracking frames, a 4-frame no-pose hold (every held frame returns the captured last-good shape rebuilt equal to the original landmarks, log text "[face] hold reason=fail ms="), 2 good frames still held, the 3rd good frame leaves, a hand-overlap hold (reason hand) and a confidence hold (reason conf).
- harness/r1-main.swift (the in2-34 issuer suite, unmodified) on the exact shipped FaceHold.swift + FaceHoldMachine.swift: 59/59 PASS (R1-REGRESSION.txt). The R1 reference file is used only here, as test support; it stays out of the wiring per the card.
- Both patches: `patch -p1` dry-run, apply, byte-compare against the patched whole files: clean.
- CameraHelperIPC-extract.swift is the verbatim enum (Pose.swift :475-715) for the Linux harness; on the Mac the real Pose.swift supplies it.

## NOT_RUN

- The macOS app build and the gor app tests (prerequisite: a Mac; both files import AppKit/SwiftUI). The Linux harness covers the adapter and the machine verbatim; the patched publishWireframe body is not compiled here.
- swift build of a gorav target: not applicable, the site is in the gor app tree.

## Judgment calls (flagged)

1. The hand frame carries joints, not a box. handBox is the joints' bounding box, skipping [0,0,0] placeholder joints; stale beyond maxFrameAge it is dropped. Without this the .hand reason never fires.
2. The hold applies to the head layer only. The blink and mesh layers read the same landmarks and are left unchanged; making them hold too is goreda's call.
3. The machine's per-held-frame log text is printed on transitions (reason change, leaving), not per frame; per-frame would repeat the growing-ms line every frame.
4. The machine's Output.headPose is not consumed: the pose layer updates from its own rect frames, which already satisfies "update only the head pose channels".
5. The machine steps on landmark-carrying frames (delivery "blink" or nil), the same frames the head layer draws from; a rect-only frame does not step it.
6. State is internal, not private, because publishWireframe is an extension in another file; this matches the existing wireLatest/onWireframe pattern.
