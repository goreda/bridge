import Foundation
import GorAVCore
import GorAVNativeProbeKit

// 195b-53 (r3): connect the ACTUAL decoded-frame producer to the lease-owning
// store. The producer is any LocalVideoDecoder emitting DecodeEvent.frameDecoded;
// its contract C1 says every delivered frame handle is released exactly once.
// This bridge makes the lease lifecycle that one release path:
//
//  - decoded(): a same-session frame is retained in the store under the
//    CALLER-SUPPLIED seek generation. A frame the store refuses (stale
//    generation, duplicate, capacity, closed) is released back to the
//    decoder AT ONCE (fail closed: never held untracked) and counted.
//  - Overflow eviction, seek-generation fence and close all release leases
//    through the store's ONE owner hook; the hook dispatches the decoder's
//    real releaseFrame. While a lease is pinned the hook is deferred to the
//    last unpin, so a consumer's handle stays valid against concurrent
//    release/seek/close.
//  - A foreign-session frame is refused WITHOUT a decoder release: it belongs
//    to another session's producer, never to this bridge.
//  - close() is async: it closes the store, then bounds-drains the in-flight
//    async decoder releases and reports exact counts. Leases still pinned at
//    close are named (deferredPinnedHandles); their decoder release still
//    fires at the last unpin, so C1 holds past close.
//
// Scope honesty: this is ownership of decoder handles only. No render-thread
// readback, no pixel bytes, no native retention claim - the decoder backend
// behind releaseFrame keeps its own native business. The portable fake
// decoder in frame-lease-tests rides this ACTUAL bridge code.

