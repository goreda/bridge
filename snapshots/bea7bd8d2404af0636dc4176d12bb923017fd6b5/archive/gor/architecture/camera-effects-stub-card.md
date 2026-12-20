# Card: the camera-effects case compiles a copy of the product's methods against a stub

**Opened** 2026-12-14. **Owner of the card:** the ops seat that landed the two-member fix.

## What is true today

`Tests/Harness/ScreenCamera/camera_effects_test.py` slices the text of `configureCameraEffects()`
through `recordCameraEffects()` out of `Sources/gor/Camera/Runtime.swift` and splices it into a small
Swift program that declares its own `AVCaptureDevice`, `Engine`, `Sink` and `CameraHelperIPC`. The
assertions are real: the program is compiled with `swiftc` and run, and a mutant that drops the
Center Stage opt-out must fail. What is not real is the type the product code is compiled against.

That stub is a copy of the product's surface, kept by hand. When the product's methods start touching
a member the stub does not declare, the case goes red for a reason that has nothing to do with the
behaviour it measures. On 2026-12-14 it did exactly that, twice in one day:

- receipt 49324851894 (head 0fec033964df): `error: cannot find 'CameraHelperIPC' in scope`, `error:
  cannot find 'sink' in scope`. `effectsTick` had moved into the sliced range and writes through
  `sink.send(CameraHelperIPC.Event(...))`.
- the same slice also reads `device.activeFormat.isCenterStageSupported`, `CameraHelperIPC.reactions`,
  `device.performEffect(for:)`, `device.availableReactionTypes` and `AVCaptureReactionType`, none of
  which the stub declared.

Each red was read as "the camera effects are broken". None of them was.

## What this commit does

The stub declares the members the sliced text touches, and nothing else changes: the assertions, the
mutant, the plist default check and the start-ordering check are untouched. The members added, by
name, because they are what drifted: `AVCaptureReactionType` (eight static cases), `CameraHelperIPC`
(`reactions`, `Event(ev:portrait:studioLight:)`), `AVCaptureDevice.Format` (`isCenterStageSupported`),
`AVCaptureDevice.activeFormat`, `AVCaptureDevice.availableReactionTypes`,
`AVCaptureDevice.performEffect(for:)`, and `Sink.send(_:)` with `Engine.sink`.

Not measured on the Linux host this was written on: `swiftc` is absent there, so the Swift program
has not been compiled. The first run is the Mac receipt this commit is dispatched for.

## What this commit does not fix, and why the card stays open

Adding members keeps today green and tomorrow red. The case still measures the product's methods
compiled against a hand-kept copy of the types they call. The fix that ends the class is the one the
architect asked for in block 2450 item (b): compile the case against the product's own declaration of
the seam - the real `AVCaptureDevice` wrapper type and the real `CameraHelperIPC` - instead of a stub
that restates them. That is a bounded change to the harness only, and it is the next step for whoever
owns this card. Until it lands, a new member in the sliced range will turn this case red again, and
the red will again be about the copy rather than about the behaviour.

## Evidence to read

- `ci-logs/gate-steps/camera_effects.log` in receipt 49326185379: the two `cannot find` errors, with
  the sliced line numbers (`main.swift:67`).
- `Sources/gor/Camera/Runtime.swift`: `applyCenterStage`, `performReactionLocked`, `effectsTick`,
  `recordCameraEffects` - every member listed above comes from these four.

## What compiling the product's real file needs, measured 2026-12-14 19:06

Adding members was stopped on the architect's order (block 2457 follow-up): a case that measures a copy
of the product is not evidence, and each member added buys one round. What the real file needs, read
from the tree:

- `Sources/gor/Camera/Runtime.swift` imports `Foundation`, `Glibc`, `Darwin` and, at line 250 onwards,
  `AVFoundation`, `Vision`, `CoreML`, `CoreMedia`, `CoreVideo`, `Accelerate`. On macOS all of those are
  system frameworks, so the imports are not the obstacle.
- The sliced region calls project types and members, not only system ones: `CameraHelperIPC` (and its
  `Command`, whose `centerStage` the method reads through `snapshot()`), `AVCaptureReactionType`, and
  the engine's own `sink`, `config`, `snapshot()`, `directLog`, `mediaLog`. `snapshot()` is defined at
  `Runtime.swift:1291`, outside the slice, so a slice can never be self-contained: it calls a member
  whose definition it does not carry.

So the honest fix is not a bigger stub. It is either (i) the product declaring the seam as a small type
or protocol the case can compile directly - block 2450 item (b), which is a product change, not a
harness change - or (ii) the case compiling the transitive closure of the product's own files, which is
a multi-file build and must be measured on a host with `swiftc`. Neither is landable unverified from a
host without a compiler, and this card is the record of that.

Last measured red, receipt 49328807824: `main.swift:18:26: error: cannot find 'snapshot' in scope`.
That member was added and then removed again when the order arrived, because adding it is the pattern
the order stops.

## The access path, measured 2026-12-14 19:11 - and the ruling that follows

Transitive compilation was the architect's decision (block 2457 follow-up): drop the slice, compile the
product's own files, read the assertions from the product's own IPC output. The closure was measured
and it starts small - `CameraHelperEngine` has one dependency, `init(sink: CameraHelperSink)`
(Runtime.swift:1184), and `CameraHelperSink` is a concrete class with `init(out: FileHandle)`
(Runtime.swift:263, :271), with `CameraHelperIPC` in Camera/Pose.swift.

Then the access path was measured, and it stops the design:

- `configureCameraEffects()` (:1373), `applyCenterStage(_:)` (:1379), `recordCameraEffects(...)` (:1434)
  and `apply(_:)` (:1303) are all `private`. The old case could call them only because it pasted the
  sliced text inside the class body.
- The one public path into them is the wire: `apply(_:)` handles `cmd: "configure"` and calls
  `applyCenterStage(command.centerStage == true)` (:1320). Nothing outside the class can post that
  command: it arrives from the helper's own command loop, which `CameraHelperCLI` (:1874) owns and
  which reads the process's stdin.

So a harness can either (i) run the whole helper as a subprocess and feed its stdin, which needs a
camera and is an integration test, not this case, or (ii) change the product so the methods are
reachable, which the architect refused and which would be testing a type the product does not ship.

Ruling, on the architect's own boundary ("if the command input cannot be driven from another process,
do not present the case as measuring the product"): the case is NOT evidence, and camera_effects stays
RED. It is not rewritten into a harness that would look like product evidence while measuring a copy,
and no member is added to the stub to buy another green round.

What would make it evidence again, and whose decision it is: an integration case that starts the helper
and speaks the wire protocol on stdin/stdout - the same path the app uses - which needs a camera device
on the host, or a product decision to expose the seam. Both are the architect's call, not a harness
rewrite.
