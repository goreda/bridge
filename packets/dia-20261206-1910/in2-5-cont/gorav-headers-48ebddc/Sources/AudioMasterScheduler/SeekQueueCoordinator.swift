import Foundation

/// Serialized owner of the presentation queue and enqueue-time tokens.
/// A seek invalidates the prior generation before the provider flush.
/// Callers supply their real decoder/packet-queue flush, not a clock-only reset.
