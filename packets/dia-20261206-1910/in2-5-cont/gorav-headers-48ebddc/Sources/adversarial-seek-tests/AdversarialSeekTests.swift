// AdversarialSeekTests - REAL adapter + REAL decoder v2 (pin 5892cd2f) + REAL k3 fixture.
// Written against the SHIPPED SeekDiagnostics seam (constructor-only; production init has none):
//   beforeNativeCall        - after entry arbitration, BEFORE av_seek_frame
//   afterNativeReturn       - after the real C call, BEFORE cleanup
//   afterCleanupBeforeReceipt - after real cleanup, BEFORE receipt
//   failAfterRealSeekAndCleanup - injected failure AFTER a real successful seek + real cleanup;
//                                 the receipt preserves the REAL rc and labels TEST INJECTION.
// Scope honesty: an injected failure after a real successful seek proves the real mutation +
// poison/receipt path, NOT an organic FFmpeg failure. Hold-gate assertions bind to the seam's
// actual operation boundary: Gate.entered proves the decoder really reached that point.
import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

