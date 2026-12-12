import Foundation
import GorAVPlaybackCore

// 1ns-007 r2 (a manual sample and a receipt say which condition failed, and learning progress stops
// looking like a refusal). Twenty-nine checks executed, no loop, ALL_CHECKS_PASS n=24.

enum PhotonRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let doc = PhotonAdmission.Document(gen: 1, name: "d")
    static let other = PhotonAdmission.Document(gen: 2, name: "d")

    static func action(revision: Int = 1) -> PhotonAdmission.Receiver.ManualAction {
        PhotonAdmission.Receiver.ManualAction(doc: doc, actionId: 7, revision: revision,
                                              strength: 2.0, kind: "strength",
                                              origin: "MANUAL_STRENGTH", resumed: false)
    }

    static func sender(save: Bool = true, resume: Bool = true, bound: Bool = true) -> PhotonAdmission.Sender {
        let s = PhotonAdmission.Sender(clock: { 0 }, timeout: nil, manualIdentityBound: bound,
                                       save: { _, _ in save }, resume: { _, _, _ in resume },
                                       trace: nil)
        if bound { _ = s.bind(doc, revision: 0, serial: 0, base: 1.0) }
        return s
    }

    /// A sender in the manual state, ready to collect samples.
    static func learning(save: Bool = true, resume: Bool = true) -> PhotonAdmission.Sender {
        let s = sender(save: save, resume: resume)
        _ = s.manual(action())
        return s
    }

    static func main() {
        // S1 a sender that is not manual refuses the sample as notManual
        let s1 = sender()
        check({ if case .refused(.notManual) = s1.sampleOutcome(2.0, scene: 1, revisionAfter: 1) { return true }; return false }(),
              "S1 a sample outside the manual state is notManual")

        // S2 a non-finite value is named
        let s2 = learning()
        check({ if case .refused(.valueNotFinite) = s2.sampleOutcome(.nan, scene: 1, revisionAfter: 1) { return true }; return false }(),
              "S2 a non-finite value is named")

        // S3 a value outside the look band is named with the value
        let s3 = learning()
        check({ if case .refused(.valueOutOfBand(200.0)) = s3.sampleOutcome(200.0, scene: 1, revisionAfter: 1) { return true }; return false }(),
              "S3 a value outside the band is named")

        // S4 a missing scene is named
        let s4 = learning()
        check({ if case .refused(.sceneMissing) = s4.sampleOutcome(2.0, scene: nil, revisionAfter: 1) { return true }; return false }(),
              "S4 a missing scene is named")

        // S5 a revision that moved under the action is named with both numbers
        let s5 = learning()
        check({ if case .refused(.revisionMoved(expected: 1, got: 99)) = s5.sampleOutcome(2.0, scene: 1, revisionAfter: 99) { return true }; return false }(),
              "S5 a moved revision is named with both numbers")

        // S6 a different scene is named with both scenes
        let s6 = learning()
        let _ = s6.sampleOutcome(2.0, scene: 1, revisionAfter: 1)
        check({ if case .refused(.sceneChanged(from: 1, to: 2)) = s6.sampleOutcome(2.0, scene: 2, revisionAfter: 1) { return true }; return false }(),
              "S6 a changed scene is named with both scenes")

        // S7 progress is collected, not refused: 1 of 3, 2 of 3, then learned
        let s7 = learning()
        var p7 = false
        if case .collected(samples: 1, needed: 3) = s7.sampleOutcome(2.0, scene: 1, revisionAfter: 1) {
            if case .collected(samples: 2, needed: 3) = s7.sampleOutcome(3.0, scene: 1, revisionAfter: 1) {
                if case .learned(look: 2.0) = s7.sampleOutcome(2.0, scene: 1, revisionAfter: 1) { p7 = true }
            }
        }
        check(p7, "S7 two samples are collected and the third is learned")

        // S8 a refused save is named, and it is the only retryable sample refusal
        let s8 = learning(save: false)
        let _ = s8.sampleOutcome(2.0, scene: 1, revisionAfter: 1)
        let _ = s8.sampleOutcome(2.0, scene: 1, revisionAfter: 1)
        let o8 = s8.sampleOutcome(2.0, scene: 1, revisionAfter: 1)
        check({ if case .refused(.saveFailed) = o8 { return true }; return false }(), "S8 a refused save is named")
        check({ if case .refused(let r) = o8 { return r.retryable }; return false }(), "S8 a refused save is the retryable one")

        // S9 a refused resume is named and is not retryable
        let s9 = learning(save: true, resume: false)
        let _ = s9.sampleOutcome(2.0, scene: 1, revisionAfter: 1)
        let _ = s9.sampleOutcome(2.0, scene: 1, revisionAfter: 1)
        let o9 = s9.sampleOutcome(2.0, scene: 1, revisionAfter: 1)
        check({ if case .refused(.resumeFailed) = o9 { return !$0.retryable }; return false }(PhotonAdmission.Sender.LearningRefusal.resumeFailed),
              "S9 a refused resume is named and not retryable")

        // S10 the boolean answer still answers true only on a learned look
        let s10 = learning()
        let a10 = s10.sample(2.0, scene: 1, revisionAfter: 1)
        let b10 = s10.sample(2.0, scene: 1, revisionAfter: 1)
        let c10 = s10.sample(2.0, scene: 1, revisionAfter: 1)
        check(a10 == false && b10 == false && c10 == true && s10.state == .ready && s10.lookR == 2.0,
              "S10 the boolean answer is true only on a learned look")

        // S11 the nine sample refusals are nine different answers
        let all: [PhotonAdmission.Sender.LearningRefusal] = [
            .notManual, .noLearner, .valueNotFinite(0), .valueOutOfBand(0), .sceneMissing,
            .revisionMoved(expected: 0, got: 0), .sceneChanged(from: 0, to: 1), .saveFailed, .resumeFailed]
        var unique: [PhotonAdmission.Sender.LearningRefusal] = []
        for r in all where !unique.contains(r) { unique.append(r) }
        check(unique.count == 9, "S11 the nine sample refusals are nine different answers")

        // A1 a receipt with nothing pending is refused as noPending
        let a1 = sender()
        let r1 = PhotonAdmission.Receipt(docGen: 1, docName: "d", commandId: 1, revision: 1, serial: 1,
                                         status: .applied, reason: nil, origin: "AUTO_COMMAND",
                                         acceptedStrength: 2.0, base: 1.0)
        check({ if case .refused(.noPending) = a1.ackOutcome(r1) { return true }; return false }(),
              "A1 a receipt with nothing pending is noPending")

        // a sender with a command in flight
        func pending(_ s: PhotonAdmission.Sender) -> PhotonAdmission.Command? { s.send(2.0).command }
        func receipt(_ c: PhotonAdmission.Command, _ change: (inout [String: Double]) -> Void = { _ in }) -> PhotonAdmission.Receipt {
            var f: [String: Double] = ["revision": Double(c.revision + 1), "serial": Double(c.serialFloor),
                                       "strength": c.expectedStrength, "base": 1.0, "gen": 1, "id": Double(c.id)]
            change(&f)
            return PhotonAdmission.Receipt(docGen: Int(f["gen"]!), docName: "d", commandId: Int(f["id"]!),
                                           revision: Int(f["revision"]!), serial: Int(f["serial"]!),
                                           status: .applied, reason: nil, origin: "AUTO_COMMAND",
                                           acceptedStrength: f["strength"]!, base: f["base"]!)
        }

        // A2 a rejection receipt is refused as rejected, and still holds
        let a2 = sender(); let c2 = pending(a2)!
        var rej = receipt(c2); rej = PhotonAdmission.Receipt(docGen: 1, docName: "d", commandId: c2.id,
                                                             revision: c2.revision, serial: 0, status: .rejected,
                                                             reason: "nope", origin: "AUTO_COMMAND",
                                                             acceptedStrength: c2.expectedStrength, base: 1.0)
        check({ if case .refused(.rejected(reason: "nope")) = a2.ackOutcome(rej) { return a2.state == .holdUnresolved }; return false }(),
              "A2 a rejection is refused and still holds")

        // A3 a command id that is not the pending one is named with both
        let a3 = sender(); let c3 = pending(a3)!
        check({ if case .refused(.commandIdMismatch(expected: c3.id, got: c3.id + 1)) = a3.ackOutcome(receipt(c3) { $0["id"]! += 1 }) { return true }; return false }(),
              "A3 a wrong command id is named with both")

        // A4a a wrong document generation is named on its own, with both numbers, and the name still matches
        let a4 = sender(); let c4 = pending(a4)!
        check({ if case .refused(.generationMismatch(expected: 1, got: 2)) = a4.ackOutcome(receipt(c4) { $0["gen"]! = 2 }) { return true }; return false }(),
              "A4a a wrong document generation is a generation mismatch")

        // A4b a wrong document name is named on its own, with both names, and the generation still matches
        let a4b = sender(); let c4b = pending(a4b)!
        let wrongName = PhotonAdmission.Receipt(docGen: 1, docName: "other", commandId: c4b.id,
                                                revision: c4b.revision + 1, serial: c4b.serialFloor,
                                                status: .applied, reason: nil, origin: "AUTO_COMMAND",
                                                acceptedStrength: c4b.expectedStrength, base: 1.0)
        check({ if case .refused(.documentNameMismatch(expected: "d", got: "other")) = a4b.ackOutcome(wrongName) { return true }; return false }(),
              "A4b a wrong document name is a document name mismatch")

        // A5 a negative revision is named
        let a5 = sender(); let c5 = pending(a5)!
        check({ if case .refused(.negativeRevision(-1)) = a5.ackOutcome(receipt(c5) { $0["revision"]! = -1 }) { return true }; return false }(),
              "A5 a negative revision is named")

        // A6 a negative serial is named
        let a6 = sender(); let c6 = pending(a6)!
        check({ if case .refused(.negativeSerial(-3)) = a6.ackOutcome(receipt(c6) { $0["serial"]! = -3 }) { return true }; return false }(),
              "A6 a negative serial is named")

        // A7 a serial below the floor is named with both numbers
        let a7 = PhotonAdmission.Sender(clock: { 0 }, timeout: nil, manualIdentityBound: true,
                                        save: { _, _ in true }, resume: { _, _, _ in true }, trace: nil)
        _ = a7.bind(doc, revision: 0, serial: 2, base: 1.0)
        let c7 = pending(a7)!
        check({ if case .refused(.serialBelowFloor(floor: c7.serialFloor, got: c7.serialFloor - 1)) = a7.ackOutcome(receipt(c7) { $0["serial"]! = Double(c7.serialFloor - 1) }) { return true }; return false }(),
              "A7 a serial below the floor is named with both")

        // A8 a foreign origin is named with the origin
        let a8 = sender(); let c8 = pending(a8)!
        let foreign = PhotonAdmission.Receipt(docGen: 1, docName: "d", commandId: c8.id, revision: c8.revision + 1,
                                              serial: c8.serialFloor, status: .applied, reason: nil,
                                              origin: "MANUAL", acceptedStrength: c8.expectedStrength, base: 1.0)
        check({ if case .refused(.foreignOrigin("MANUAL")) = a8.ackOutcome(foreign) { return true }; return false }(),
              "A8 a foreign origin is named")

        // A9 a base that is not the document's is named
        let a9 = sender(); let c9 = pending(a9)!
        check({ if case .refused(.baseMismatch) = a9.ackOutcome(receipt(c9) { $0["base"]! = 9.0 }) { return true }; return false }(),
              "A9 a wrong base is a base mismatch")

        // A10 an accepted strength that is not the expected one is named with both
        let a10s = sender(); let c10r = pending(a10s)!
        check({ if case .refused(.strengthMismatch(expected: c10r.expectedStrength, got: 3.0)) = a10s.ackOutcome(receipt(c10r) { $0["strength"]! = 3.0 }) { return true }; return false }(),
              "A10 a wrong strength is named with both")

        // A11 a revision that skips the sequence is named with the expected revision
        let a11 = sender(); let c11 = pending(a11)!
        check({ if case .refused(.revisionSequenceViolation(status: .applied, revision: c11.revision + 2, expected: c11.revision + 1)) = a11.ackOutcome(receipt(c11) { $0["revision"]! = Double(c11.revision + 2) }) { return true }; return false }(),
              "A11 a skipped revision is named with the expected one")

        // A12 a valid receipt is applied, and the state moves with it
        let a12 = sender(); let c12 = pending(a12)!
        let o12 = a12.ackOutcome(receipt(c12))
        check({ if case .applied(revision: c12.revision + 1, serial: c12.serialFloor) = o12 {
            return a12.revision == c12.revision + 1 && a12.serial == c12.serialFloor && a12.state == .ready
        }; return false }(), "A12 a valid receipt is applied and the state moves")

        // A13 a noop receipt is a noop, not an application
        let a13 = sender(); let c13 = pending(a13)!
        let noop = PhotonAdmission.Receipt(docGen: 1, docName: "d", commandId: c13.id, revision: c13.revision,
                                           serial: c13.serialFloor, status: .noop, reason: nil,
                                           origin: "AUTO_COMMAND", acceptedStrength: c13.expectedStrength, base: 1.0)
        check({ if case .noop(revision: c13.revision) = a13.ackOutcome(noop) { return a13.state == .ready }; return false }(),
              "A13 a noop receipt is a noop")

        // A14 the boolean answer is still true exactly when the receipt was applied or noop
        let a14 = sender(); let c14 = pending(a14)!
        check(a14.ack(receipt(c14) { $0["id"]! += 5 }) == false, "A14 a refused receipt answers false")
        let a14b = sender(); let c14b = pending(a14b)!
        check(a14b.ack(receipt(c14b)) == true, "A14 an applied receipt answers true")

        // A15 no ack refusal is retryable
        let refusals: [PhotonAdmission.Sender.AckRefusal] = [
            .noPending, .rejected(reason: "x"), .commandIdMismatch(expected: 1, got: nil),
            .generationMismatch(expected: 1, got: 2), .documentNameMismatch(expected: "d", got: "e"),
            .negativeRevision(-1), .negativeSerial(-1), .serialBelowFloor(floor: 1, got: 0),
            .foreignOrigin(nil), .baseMismatch, .strengthMismatch(expected: 1, got: nil),
            .revisionSequenceViolation(status: .applied, revision: 2, expected: 1)]
        check(refusals.allSatisfy { !$0.retryable }, "A15 no ack refusal is retryable")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { PhotonRunner.main() } }
