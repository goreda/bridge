/// A missing receipt is distinct from a receipt reporting zero drops.
public enum AudioRingDropsReading: Equatable, Sendable {
    case unavailable
    case counts(droppedFrames: UInt64, droppedBytes: UInt64,
                partialTailDrops: UInt64, underrunFrames: UInt64)
}

public enum AudioRingDropsRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case inconsistentReceipt(droppedFrames: UInt64, droppedBytes: UInt64)

    public var description: String {
        switch self {
        case let .inconsistentReceipt(droppedFrames, droppedBytes):
            return "audio-ring-drops: inconsistent receipt (droppedFrames: \(droppedFrames), droppedBytes: \(droppedBytes))"
        }
    }
}

public func audioRingDrops(_ receipt: PCMRingReceipt?) -> Result<AudioRingDropsReading, AudioRingDropsRefusal> {
    guard let receipt else { return .success(.unavailable) }
    // Dividing the byte count gives the same bound without overflowing at UInt64.max.
    guard receipt.droppedFrames <= receipt.droppedBytes / UInt64(SPSCPCMRing.bytesPerFrame) else {
        return .failure(.inconsistentReceipt(droppedFrames: receipt.droppedFrames,
                                            droppedBytes: receipt.droppedBytes))
    }
    return .success(.counts(droppedFrames: receipt.droppedFrames,
                            droppedBytes: receipt.droppedBytes,
                            partialTailDrops: receipt.partialTailDrops,
                            underrunFrames: receipt.underrunFrames))
}
