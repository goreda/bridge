// Provider release: a proof that can only be minted from the full conjunction,
// and a named refusal for every way a partial conjunction fails.
// Row: SINK-DOC-COPY (refill r1, rank 2).
//
// The shipped sink (Sources/GorAVMacShell/AudioUnitSink.swift, 94,024 B,
// 1,588 lines, blob c99229f0) retires a generation, detaches its context at
// :1317 and appends a teardown note - and never releases the retained root. The
// docs copy of the same file (docs/aul12/AudioUnitSink.swift, 94,689 B, 1,603
// lines, blob b88b34c8) carries the release on the clean path: an "r3.1 (AUL-12)"
// block that mints `ProviderReleaseProof.proven(after:)` from
// ProviderReleaseEvidence - dispose status, readers drained, producer witnessed,
// receipt generation - and reclaims the registration only when the proof exists.
// The copy is in no target (`aul12` appears in no manifest and nowhere else in
// the repo), so the shipped sink cannot borrow it.
//
// The failure this card types is the one the docs block guards: a retained root
// that is never reclaimed keeps the audio unit alive past close. The user sees
// it as a device that stays claimed - another app cannot take it, and a second
// open can fail - with nothing in the ledger saying why.
//
// This file does not edit either copy and does not release anything: it types
// the conjunction, so a caller can only reclaim with a proof, and a partial
// conjunction is refused by name.
//
// Pure values only: no AudioToolbox, no I/O, Linux-buildable.
import Foundation

/// The four facts a release needs, from the same generation.
public struct ProviderReleaseEvidence: Equatable, Sendable {
    public let registrationID: String
    public let generation: UInt64
    /// OSStatus from dispose; zero (noErr) is the only accepted value.
    public let disposeStatus: Int32
    /// Admitted readers still attached; a release needs zero.
    public let readersDrained: Int
    /// The producer witnessed this generation's end.
    public let producerWitnessed: Bool
    /// The generation the receipt was taken from.
    public let receiptGeneration: UInt64

    public init(registrationID: String, generation: UInt64, disposeStatus: Int32,
                readersDrained: Int, producerWitnessed: Bool, receiptGeneration: UInt64) {
        self.registrationID = registrationID
        self.generation = generation
        self.disposeStatus = disposeStatus
        self.readersDrained = readersDrained
        self.producerWitnessed = producerWitnessed
        self.receiptGeneration = receiptGeneration
    }
}

/// Why the conjunction did not hold. One case per condition, judged in a fixed
/// order so a partial conjunction reports the first thing that failed.
public enum ProviderReleaseRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case disposeFailed(status: Int32)
    case readersAttached(count: Int)
    case producerUnwitnessed
    case receiptFromAnotherGeneration(receipt: UInt64, generation: UInt64)

    public var description: String {
        switch self {
        case .disposeFailed(let status):
            return "provider release refused: dispose returned \(status), not noErr"
        case .readersAttached(let count):
            return "provider release refused: \(count) admitted reader(s) still attached"
        case .producerUnwitnessed:
            return "provider release refused: the producer did not witness this generation"
        case .receiptFromAnotherGeneration(let receipt, let generation):
            return "provider release refused: receipt is from generation \(receipt), not \(generation)"
        }
    }
}

/// The proof. Only `proven(after:)` can mint one, and it mints only from a full
/// conjunction, so holding a proof means the four facts held together.
public struct ProviderReleaseProof: Equatable, Sendable {
    public let registrationID: String
    public let generation: UInt64

    private init(registrationID: String, generation: UInt64) {
        self.registrationID = registrationID
        self.generation = generation
    }

    /// The conjunction, judged in this order: dispose, readers, witness, receipt.
    public static func proven(after evidence: ProviderReleaseEvidence)
        -> Result<ProviderReleaseProof, ProviderReleaseRefusal> {
        guard evidence.disposeStatus == 0 else {
            return .failure(.disposeFailed(status: evidence.disposeStatus))
        }
        guard evidence.readersDrained == 0 else {
            return .failure(.readersAttached(count: evidence.readersDrained))
        }
        guard evidence.producerWitnessed else {
            return .failure(.producerUnwitnessed)
        }
        guard evidence.receiptGeneration == evidence.generation else {
            return .failure(.receiptFromAnotherGeneration(receipt: evidence.receiptGeneration,
                                                          generation: evidence.generation))
        }
        return .success(ProviderReleaseProof(registrationID: evidence.registrationID,
                                             generation: evidence.generation))
    }
}
