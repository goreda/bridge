# CAM1-CHECK (row 1ns-48). Lab: 1ns. Read-only.

Labels: READ-ONLY = text read on a Linux clone. EXECUTED-ON-LINUX = grep, sed, wc only. Nothing compiled or run; no compile claim. Darwin behavior NOT_RUN.

## Hold
Sensing.swift, Eyes.swift, any photon-grain.lua, PhotonGrain*.swift, licensed fonts and Tests/GrainReliability were NOT opened, copied, quoted or compared. Greps were limited to named files or used exclusions for those names. Every site that lives in Sensing.swift is marked "NOT DONE by hold".

## Inputs used
- Bridge clone goreda/bridge HEAD b28e824152e94656d84a2d8c435b0ea2ba422daf (the task names base 29203b38; clone is newer).
- Camera helper: snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69/archive/gor/Sources/gor/Camera/Runtime.swift (1055 lines) and PoseFrameQuality.swift (33 lines). This snapshot is OLDER than the delivery tip. Line numbers do not carry to the tip.
- Presenter: snapshots/LATEST/gorav (Sources/GorAVMetalPresenter, GorAVPlaybackCore). snapshots/README.md says LATEST stopped on 2026-11-07 and is stale. Also older than gorav main 48ebddc.
- Sensing.swift: NOT opened (hold).

## What a LiveSource would have to carry
No type named LiveSource exists in the gorav snapshot (grep, 0 hits outside held names) or in the camera helper files read. The nearest existing contract is FrameSource (GorAVPlaybackCore/PlaybackCore.swift:182) with SourceEvent (:176-181): frame(SourceFrame), temporarilyUnavailable, ended(SourceEndReason), failed(Int32). Items a camera LiveSource would have to carry, taken from what the camera path produces today and what the presenter checks today:
1. A frame payload: a CVPixelBuffer (BGRA, single plane, see table) or RGBA bytes, with width and height.
2. A time stamp: the helper has pts (Runtime.swift:849) and host-clock age (:850-851); the presenter wants ptsSeconds and durationSeconds (PlaybackCore.swift:76-77). A live camera has no duration field in the helper.
3. A frame identity the presenter accepts: sessionID, sessionGeneration, strictly increasing sequence, surfaceRevision (SurfaceContract.swift:44-54). The helper carries a generation (Runtime.swift:852, :806) and no sequence.
4. Provenance/ownership for the native path: VTFramePayload.provenance and NativeFrameOwnership (PlaybackCore.swift:107-108). The helper has none.
5. A terminal state: ended or failed. The helper signals child exit and stop completion, not an end event for a frame stream (Runtime.swift:134, :218).
6. A queue/seek barrier only if it declares a queue (QueuedFrameSource, PlaybackCore.swift:198). Camera has no seek.
7. A digest string (SourceFrame.digest, PlaybackCore.swift:78).

## CVPixelBuffer sites in the camera path (Runtime.swift and PoseFrameQuality.swift)
Format: BGRA = kCVPixelFormatType_32BGRA, one plane. Owner = who holds the reference or memory. Queue = where the line runs.

| # | file:line | Action | Pixel format | Owner | Queue |
| - | - | - | - | - | - |
| 1 | Runtime.swift:763 | videoSettings request for the capture output | BGRA requested | AVCaptureVideoDataOutput (system) | sessionQueue (:493) when configured |
| 2 | Runtime.swift:683, :765 | setSampleBufferDelegate(self, queue: frameQueue) | n/a | CameraHelperEngine | frameQueue (:494) |
| 3 | Runtime.swift:804 | captureOutput receives CMSampleBuffer | BGRA (per #1) | AVFoundation owns sample buffer; valid for the callback | frameQueue |
| 4 | Runtime.swift:828 | CMSampleBufferGetImageBuffer, bound to `pixelBuffer` | BGRA | AVFoundation buffer pool; engine takes a strong Swift reference (retained by ARC) | frameQueue |
| 5 | Runtime.swift:855 | CVPixelBufferGetWidth/Height into Frame | BGRA | same | frameQueue |
| 6 | Runtime.swift:868 | HeadTracker.averageLumaSingleRegion(of: pixelBuffer) (call) | BGRA assumed | callee reads; callee body NOT DONE by hold if in Sensing.swift (definition site not opened) | frameQueue |
| 7 | Runtime.swift:885 | blinkWorker.infer(pixelBuffer, ...) inside blinkVisionQueue.async; closure captures pixelBuffer | BGRA | closure holds a strong reference until it returns | blinkVisionQueue (:497) |
| 8 | Runtime.swift:905-912 | visionQueue/ambientVisionQueue.async { process(pixelBuffer, ...) }; closure captures pixelBuffer | BGRA | closure holds a strong reference | visionQueue (:495) or ambientVisionQueue (:496) |
| 9 | Runtime.swift:916 | process(_ pixelBuffer: CVPixelBuffer, ...) parameter | BGRA | caller's reference | vision queues |
| 10 | Runtime.swift:919, :926 | headWorker.infer / ambientWorker.infer(pixelBuffer ...) | BGRA | caller's reference | vision queues |
| 11 | Runtime.swift:342 | infer(_ pixels: CVPixelBuffer, ...) parameter | BGRA | caller's reference | vision queues |
| 12 | Runtime.swift:364 | CVPixelBufferGetBytesPerRow/GetHeight | BGRA | same | vision queues |
| 13 | Runtime.swift:367-370 | LockBaseAddress(.readOnly), GetBaseAddress, copy bytes into Data, Unlock (unlock on both the failure path :368 and normal path :370) | BGRA | locks the caller's buffer for the copy only | vision queues |
| 14 | Runtime.swift:930 | VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up) | BGRA | Vision reads during the call | vision queues |
| 15 | Runtime.swift:940, :960, :969 | HeadTracker.averageLumaTwoRegion(of: pixelBuffer, ...) (calls) | BGRA assumed | callee body NOT DONE by hold if in Sensing.swift | vision queues |
| 16 | Runtime.swift:971, :1005 | measureQuality(pixelBuffer, frame:) | BGRA | same | vision queues |
| 17 | Runtime.swift:974 | HeadTracker.averageLumaSingleRegion(of: pixelBuffer) (call) | BGRA assumed | callee body NOT DONE by hold if in Sensing.swift | vision queues |
| 18 | Runtime.swift:1015 | PoseFrameQuality.measure(pixelBuffer, ...) | BGRA | same | vision queues |
| 19 | PoseFrameQuality.swift:7 | measure(_ buffer: CVPixelBuffer ...) | must be BGRA | caller's reference | caller's queue |
| 20 | PoseFrameQuality.swift:8 | CVPixelBufferGetPixelFormatType == 32BGRA, else returns nil | BGRA enforced | n/a | caller's queue |
| 21 | PoseFrameQuality.swift:9-10 | LockBaseAddress(.readOnly) and defer Unlock | BGRA | locks the caller's buffer | caller's queue |
| 22 | PoseFrameQuality.swift:11-12 | GetBaseAddress, GetWidth/Height/BytesPerRow | BGRA | same | caller's queue |
| 23 | Runtime.swift:439-440 | CVPixelBufferCreate(w, h, 32BGRA) in the worker child process; nil attributes (no Metal or IOSurface flags) | BGRA | worker child process owns it, local to the loop | worker process main thread (cli loop, :427) |
| 24 | Runtime.swift:441-447 | LockBaseAddress([]), row-by-row memcpy from the received bytes, Unlock | BGRA | same | worker process main thread |
| 25 | Runtime.swift:439 and :443 | Early `return 4` when GetBaseAddress fails comes after Lock at :441 without a matching Unlock on that path (READ-ONLY reading; the process exits with that code) | BGRA | worker process | worker process main thread |

Release: there is no explicit CVPixelBufferRelease or Unmanaged call in either file (grep, 0 hits for "release", "retain", "Unmanaged" apart from comments). Buffer lifetime is ARC only. The buffer is NOT copied for transport except as raw rows into the worker pipe (#13); the parent never sends a CVPixelBuffer anywhere. The CameraHelperIPC events that leave the helper are Frame scalars and landmark data (Runtime.swift:921, :927, :890), not pixels.

## Presenter input side today (snapshots/LATEST/gorav, stale)
- MetalPresenter.show(_ frame: SourceFrame) async -> Bool: GorAVMetalPresenter/core/MetalPresenter.swift:312. Rejects any frame with vtPayload != nil (:315), requires pixelPayload (:316-319). Work runs in MainActor.run (:320).
- show(_ frame: SourceFrame, admission ticket:) at MetalPresenter.swift:383: ticketed path, refuses with no authority bound.
- SourceFrame: PlaybackCore.swift:75-87 (ptsSeconds, durationSeconds, digest, pixelPayload, vtPayload).
- PixelPayload: PlaybackCore.swift:66-74: RGBA bytes, width*4 stride, [UInt8].
- VTFramePayload: PlaybackCore.swift:126-150: pixelBuffer, ownership, width, height, matrix, ioSurfaceBacked, cvPixelFormat.
- Admission: VTZeroCopyAdmission.isTexturable accepts only kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange (PlaybackCore.swift:149-151).
- Upload: MetalRenderer.upload(vtFrame:identity:) MetalRenderer.swift:691. Checks: identity (:693-696), sequence > lastSequence (:697-699), provenance admits producer source and pts (:700-704), isTexturable and format/width/height equal the buffer and CVPixelBufferGetPlaneCount == 2 (:705-709), max texture side.
- FrameSource: PlaybackCore.swift:182 `func nextEvent() async -> SourceEvent`; SourceEvent :176-181.
- CVPixelBufferTap.swift:14-: metadata and pixel copy from a decoded buffer (non-planar and planar both handled, :32-36). Not an input to show().

## Mismatch list (named only, nothing proposed)
M1. No LiveSource type exists. FrameSource is pull-based (nextEvent async); the camera helper pushes from captureOutput on frameQueue.
M2. Pixel format: camera buffers are BGRA single plane (Runtime.swift:763). The presenter's native path admits only NV12 video-range with 2 planes (PlaybackCore.swift:149-151; MetalRenderer.swift:705-709). The comment at MetalRenderer.swift:688 mentions a BGRA blit, but the guard at :705-709 rejects BGRA and 1-plane buffers.
M3. The CPU path wants RGBA bytes (PixelPayload, PlaybackCore.swift:66-74). The camera has BGRA, so byte order differs. No conversion exists on the camera side.
M4. The camera pixel buffer never leaves the helper process as a buffer. Only scalars, landmarks and quality values cross the IPC (Runtime.swift:890, :921, :927). The only pixel transport is rows to the worker pipe (#13, #24), and it is worker-bound, not presenter-bound. Nothing in the read files carries pixels to the presenter.
M5. Ownership: camera path uses ARC references in queue closures (#7, #8) and drops the buffer after inference. The native presenter path expects NativeFrameOwnership(retaining:provenance:) (PlaybackCore.swift:107-108, :143), with provenance admitted against the producer source at upload (MetalRenderer.swift:700-704). The camera has no provenance record.
M6. Identity: presenter requires sessionID, generation and strictly increasing sequence (SurfaceContract.swift:44-54, MetalRenderer.swift:693-699). The camera has generation (Runtime.swift:852) but no sequence or sessionID.
M7. Queue: camera frames are on frameQueue (:494) and vision queues (:495-497). The presenter show() hops to MainActor (MetalPresenter.swift:320). No hop from camera queues to MainActor exists in the files read.
M8. Time: camera has a live pts and age (Runtime.swift:849-851), with no duration. The presenter reads ptsSeconds and durationSeconds and bumps trackRevision when pts goes backward (MetalPresenter.swift:324-326). A camera clock has not been checked against that rule.
M9. IOSurface/Metal compatibility: the worker-side buffer is created without Metal or IOSurface attributes (Runtime.swift:440); the presenter's own BGRA buffer creation sets Metal and IOSurface attributes (CVPixelBufferTap.swift:100-101). Whether capture-output buffers carry IOSurface was not established (no check in the read files).
M10. Terminal states: presenter side expects ended/failed events (PlaybackCore.swift:178-180). Camera side has child-exit and stop completion only (Runtime.swift:134, :218).
M11. Admission: the unticketed show() and the ticketed show(_:admission:) differ for native frames (MetalPresenter.swift:315 vs :383). Which one a camera frame would use is not defined.
M12. Sites in Sensing.swift (HeadTracker.averageLuma* callee bodies, any CVPixelBuffer handling in it): NOT DONE by hold.
M13. Age: the camera snapshot (a8153e1a) is older than the delivery tip, and LATEST gorav is stale and older than 48ebddc. Every line number here may have moved.

## Measured vs not
- Measured (READ-ONLY, EXECUTED-ON-LINUX grep/sed): the file:line sites above, from the named snapshot files only.
- Not measured: runtime behavior, actual buffer pool or IOSurface backing, queue behavior under load, Darwin, compile, any Sensing.swift content, the delivery tip.
