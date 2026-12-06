import Foundation
import GorAVNativeProbeKit

// R5 (arch-195b): metadata bookkeeping only, not a pixel tap or readback.
// A handle here is not proof of live pixels. Consumes frame metadata OFF
// the render path: bounded FIFO with explicit overflow policy, rate limiting,
// per-session fencing, and a latest-frame readback for screenshots. Every
// decision is receipt-counted; nothing is dropped silently. Pixel bytes are
// never retained here - the tap carries the lease identity + metadata, and
// readback copies happen through the caller's hook against the live lease.
//
// 195b-53 (review r2): with a FrameLeaseStore attached the tap also does
// lease-ownership BOOKKEEPING: accepted frames are retained in the store
// under the CALLER-SUPPLIED seek generation (offerLeased), FIFO overflow
// evictions logically release the evicted frame's lease, and seek
// generations are fenced by the store. The store's hook is a bookkeeping
// notification only - no native pixel retention is claimed here. With no
// store attached (default) every verdict, counter and ordering is exactly
// as before: the lease plumbing is strictly additive and the metadata-only
// mode stays valid. The plain generation-less offer REFUSES in lease mode
// (generationRequired): an in-flight frame must never be revived under the
// store's current generation.

