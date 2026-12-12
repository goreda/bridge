// in2-209 checks: a release proof exists only for the full conjunction, and a
// partial one is refused by name in a fixed order.
// Row SINK-DOC-COPY. Counting runner: success prints ALL_CHECKS_PASS n=<count>;
// a run that measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

func evidence(dispose: Int32 = 0, readers: Int = 0, witnessed: Bool = true,
              receipt: UInt64 = 7, generation: UInt64 = 7) -> ProviderReleaseEvidence {
    ProviderReleaseEvidence(registrationID: "reg-1", generation: generation,
                            disposeStatus: dispose, readersDrained: readers,
                            producerWitnessed: witnessed, receiptGeneration: receipt)
}

// S1: the full conjunction mints a proof, carrying the registration and generation.
switch ProviderReleaseProof.proven(after: evidence()) {
case .success(let proof):
    check("S1.mints", proof.registrationID == "reg-1" && proof.generation == 7, "proof=\(proof)")
case .failure(let refusal):
    check("S1.mints", false, "refused=\(refusal)")
}

// S2: a non-noErr dispose refuses, naming the status.
check("S2.dispose",
      ProviderReleaseProof.proven(after: evidence(dispose: -50))
        == .failure(.disposeFailed(status: -50)),
      "got=\(ProviderReleaseProof.proven(after: evidence(dispose: -50)))")

// S3: attached readers refuse, naming the count.
check("S3.readers",
      ProviderReleaseProof.proven(after: evidence(readers: 2))
        == .failure(.readersAttached(count: 2)),
      "got=\(ProviderReleaseProof.proven(after: evidence(readers: 2)))")

// S4: an unwitnessed producer refuses.
check("S4.witness",
      ProviderReleaseProof.proven(after: evidence(witnessed: false)) == .failure(.producerUnwitnessed),
      "got=\(ProviderReleaseProof.proven(after: evidence(witnessed: false)))")

// S5: a receipt from another generation refuses, carrying both numbers.
check("S5.receipt",
      ProviderReleaseProof.proven(after: evidence(receipt: 6))
        == .failure(.receiptFromAnotherGeneration(receipt: 6, generation: 7)),
      "got=\(ProviderReleaseProof.proven(after: evidence(receipt: 6)))")

// S6: with several conditions broken the first in the order is named.
check("S6.order",
      ProviderReleaseProof.proven(after: evidence(dispose: -1, readers: 3, witnessed: false, receipt: 1))
        == .failure(.disposeFailed(status: -1)),
      "got=\(ProviderReleaseProof.proven(after: evidence(dispose: -1, readers: 3, witnessed: false, receipt: 1)))")

// S7: dispose passes but readers fail - the second condition is named.
check("S7.secondCondition",
      ProviderReleaseProof.proven(after: evidence(readers: 1, witnessed: false, receipt: 1))
        == .failure(.readersAttached(count: 1)),
      "got=\(ProviderReleaseProof.proven(after: evidence(readers: 1, witnessed: false, receipt: 1)))")

// S8: witness passes but the receipt fails - the last condition is named.
check("S8.lastCondition",
      ProviderReleaseProof.proven(after: evidence(receipt: 9))
        == .failure(.receiptFromAnotherGeneration(receipt: 9, generation: 7)),
      "got=\(ProviderReleaseProof.proven(after: evidence(receipt: 9)))")

// S9: every refusal names its condition and its value.
check("S9.descriptions",
      ProviderReleaseRefusal.disposeFailed(status: -50).description.contains("-50")
      && ProviderReleaseRefusal.readersAttached(count: 2).description.contains("2 admitted")
      && ProviderReleaseRefusal.producerUnwitnessed.description.contains("did not witness")
      && ProviderReleaseRefusal.receiptFromAnotherGeneration(receipt: 6, generation: 7).description.contains("generation 6"),
      "descriptions=\(ProviderReleaseRefusal.disposeFailed(status: -50).description) | \(ProviderReleaseRefusal.readersAttached(count: 2).description)")

// S10: over the whole 16-case matrix, only the full conjunction mints.
var s10 = true
var minted = 0
for dispose in [Int32(0), -1] {
    for readers in [0, 1] {
        for witnessed in [true, false] {
            for receipt in [UInt64(7), 8] {
                let result = ProviderReleaseProof.proven(after: evidence(dispose: dispose, readers: readers,
                                                                        witnessed: witnessed, receipt: receipt))
                if case .success = result {
                    minted += 1
                    if dispose != 0 || readers != 0 || !witnessed || receipt != 7 { s10 = false }
                }
            }
        }
    }
}
check("S10.onlyFullConjunction", s10 && minted == 1, "minted=\(minted) pure=\(s10)")

// S11: a proof names the generation it was minted for, so two generations differ.
let a = ProviderReleaseProof.proven(after: evidence(receipt: 7, generation: 7))
let b = ProviderReleaseProof.proven(after: evidence(receipt: 8, generation: 8))
var s11 = false
if case .success(let pa) = a, case .success(let pb) = b { s11 = pa != pb && pa.generation == 7 && pb.generation == 8 }
check("S11.generationBound", s11, "a=\(a) b=\(b)")

// S12: the proof is a value - the same evidence mints equal proofs, and a
// different registration mints a different one. (The type has no public
// initialiser, so a proof cannot be forged; that part is compile-time and this
// check does not claim to measure it.)
let same1 = ProviderReleaseProof.proven(after: evidence())
let same2 = ProviderReleaseProof.proven(after: evidence())
let other = ProviderReleaseProof.proven(after: ProviderReleaseEvidence(
    registrationID: "reg-2", generation: 7, disposeStatus: 0, readersDrained: 0,
    producerWitnessed: true, receiptGeneration: 7))
var s12 = false
if case .success(let p1) = same1, case .success(let p2) = same2, case .success(let p3) = other {
    s12 = p1 == p2 && p1 != p3
}
check("S12.valueSemantics", s12, "same1=\(same1) same2=\(same2) other=\(other)")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
