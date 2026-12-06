import Foundation

/// Bounds-checked big-endian reader over a byte slice. Every out-of-range
/// access throws `DemuxError.truncated`; there are no unsafe reads.
