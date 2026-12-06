import Foundation
import GorAVNativeProbeKit

// 195b-53 (R5, review r2): lease-ownership BOOKKEEPING for retained decoded
// frames kept off the render path. This store is the bookkeeping spine: it
// tracks which frame leases are outstanding, under which seek generation,
// against a bounded count+byte budget, and it notifies the owner's
// bookkeeping through ONE release hook on every release path (explicit,
// overflow eviction, seek-generation fence, close). It does NOT retain or
// free pixel bytes itself, and the hook is a bookkeeping notification: actual
// native pixel retention/deallocation is the owner backend's business behind
// that hook and remains open work (GPU readback/screenshot and native pixels
// are explicitly not claimed here). The portable fake owner in
// frame-lease-tests rides this actual bookkeeping code.
//
// Pinning (review r3): pin/unpin gives an accessor a liveness guarantee. A
// release, fence, close or overflow eviction of a PINNED lease takes effect
// in the bookkeeping immediately (the lease is logically released: new pins
// and accesses refuse) but the owner release hook is DEFERRED until the last
// unpin, so a concurrent accessor can never have the owner's pixels freed
// under it. Overflow eviction never selects a pinned lease; if no unpinned
// lease can be evicted the retain refuses typed.
//
// Fences: a lease carries the CALLER-SUPPLIED seek generation it was
// retained under (never stamped by the store), so an old in-flight frame
// offered after a seek refuses stale instead of being revived under the
// current generation. Access requires the caller's generation to equal both
// the store's current generation and the lease's own generation.
//
// Thread safety: all state is lock-guarded. The release hook is invoked
// WITHOUT the store lock held, so an owner hook that re-enters the store
// cannot deadlock.

