// CachePolicyConsumption: pure consumption seam for the per-source cache
// tuning policy (GORAV-CACHE-PARITY row). No I/O, no module coupling: the
// router decision shape is mirrored, not imported, so the seam stays
// testable in isolation and the real call sites keep their own types.
//
// Consumption points identified from code (base c1431906):
//  - Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift:768
//    video open: remoteOpenOptions.validatedForOpen() - the per-open point
//    where this seam's resolved consumption would be applied for video.
//  - Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift:334
//    audio open: same shape for the audio path.
//  - Sources/GorAVCore/OpenURLRouter.swift:64 (route(_:), cases at :14-:22)
//    classification point where the source class - and therefore the
//    CacheSourceKind - is first known.
//  - Sources/GorAVPlaybackCore/HLSVODSource.swift:35 (prepare(...)) -
//    HLS VOD segment preparation, per-segment cache consumption.
//  - Sources/GorAVPlaybackCore/PlaybackCore.swift:207 (SourceSession) -
//    session scope where a CacheAccounting(capacity:) would be created per
//    opened source; CacheAccounting has NO consumer in Sources/ today
//    (typed gap: policy and accounting are both lab/new and unwired).
// This seam models the first site (:768): resolve the immutable policy for
// the routed source BEFORE open, in the same pre-open position as
// validatedForOpen, and hand the call site one immutable value.
import Foundation

/// Mirror of the router's decision shape (OpenURLRouter.swift:64) reduced to
/// the cache-relevant classes. Not an import: the seam stays pure and the
/// mapping here is the single documented translation point.
