import Foundation
// Driver for export_capability_derived_test.py: compiled with the REAL Export/Encoding.swift and ExportCapabilityDerived.swift (Foundation only).
func req(_ c: Bool, _ m: String) { if !c { print("REQ-FAIL", m); exit(1) } }
let E = ExportCapabilityDerivation.self
// 1 nothing bound: only the provider leg can be present, never startCapable
let none = E.derive(evidence: .unbound, providerAssigned: true)
req(!none.startCapable, "unbound must not be start capable")
req(none.startProviderAssigned.isPresent && !none.encoderLinked.isPresent && !none.frameSealChannel.isPresent, "unbound legs")
req(none.encoderLinked.reason == E.reasonNoDeclaration && none.frameSealChannel.reason == E.reasonNoChannel, "unbound reasons")
req(none.absentLegs.count == 2 && none.absentLegs.allSatisfy { !$0.reason.isEmpty }, "every absent leg carries a reason")
// 2 negative evidence stays absent (declared but false is not present)
let neg = E.derive(evidence: ExportCapabilityEvidence(encoder: { ExportEncoderDeclaration(linked: false) }, channel: { ExportChannelEvidence(composed: false) }), providerAssigned: true)
req(!neg.encoderLinked.isPresent && neg.encoderLinked.reason == E.reasonNotLinked, "linked=false is absent")
req(neg.frameSealChannel.reason == E.reasonChannelNotComposed, "false evidence stays absent with its own reason")
req(!neg.startCapable, "negative evidence is not start capable")
// 3 each single missing leg blocks start; all three present = start capable
func ev(enc: Bool, ch: Bool) -> ExportCapabilityEvidence {
    ExportCapabilityEvidence(encoder: { ExportEncoderDeclaration(linked: enc, evidence: ["id": "declared"]) }, channel: { ExportChannelEvidence(composed: ch, evidence: ["ch": "1"]) })
}
for (enc, ch, prov) in [(false, true, true), (true, false, true), (true, true, false)] {
    req(!E.derive(evidence: ev(enc: enc, ch: ch), providerAssigned: prov).startCapable, "one missing leg must block start \(enc) \(ch) \(prov)")
}
let all = E.derive(evidence: ev(enc: true, ch: true), providerAssigned: true)
req(all.startCapable && all.absentLegs.isEmpty, "all three present")
req(all.encoderLinked.evidence["id"] == "declared" && all.frameSealChannel.evidence["ch"] == "1", "evidence map is carried")
// 4 the source: first state absent, cached read has no I/O, bind + refresh
let sync = DispatchQueue(label: "t.compute"); let main = DispatchQueue(label: "t.deliver")
var assigned = false
let lk = NSLock()
let src = BoundExportCapability(providerAssigned: { lk.lock(); defer { lk.unlock() }; return assigned }, computeQueue: sync, deliverQueue: main)
req(!src.cachedSnapshot.startCapable && !src.cachedSnapshot.encoderLinked.isPresent, "first state: nothing claimed")
var readerCalls = 0
src.bind { $0 = ev(enc: true, ch: true); let inner = $0.encoder; $0.encoder = { readerCalls += 1; return inner() } }
_ = src.cachedSnapshot; _ = src.cachedSnapshot
req(readerCalls == 0, "a cached read never runs an evidence reader")
lk.lock(); assigned = true; lk.unlock()
req(src.cachedSnapshot.startProviderAssigned.isPresent && !src.cachedSnapshot.startCapable, "provider leg is live, evidence legs wait for a refresh")
let done = DispatchSemaphore(value: 0); var got: ExportCapability?
src.refresh { got = $0; done.signal() }
req(done.wait(timeout: .now() + 5) == .success, "refresh delivers")
req(readerCalls == 1, "refresh runs the reader once")
req(got?.startCapable == true && src.cachedSnapshot.startCapable, "after refresh with all evidence: start capable")
// 5 evidence withdrawn: the next refresh takes the capability away again
src.bind { $0.channel = { ExportChannelEvidence(composed: false) } }
let done2 = DispatchSemaphore(value: 0)
src.refresh { got = $0; done2.signal() }
req(done2.wait(timeout: .now() + 5) == .success, "second refresh delivers")
req(got?.startCapable == false && !src.cachedSnapshot.startCapable && src.cachedSnapshot.frameSealChannel.reason == E.reasonChannelNotComposed, "withdrawn channel evidence removes start capability")
// 6 a hung evidence reader cannot wedge the refresh: the leg is a typed absent inside the bound, the other legs still answer, and a second refresh does not stack a second read
let hungRelease = DispatchSemaphore(value: 0); let hungLock = NSLock(); var hungStarts = 0
let boundedSrc = BoundExportCapability(providerAssigned: { true }, computeQueue: DispatchQueue(label: "t.c2"), deliverQueue: DispatchQueue(label: "t.d2"), legBound: 0.5)
let diagLock = NSLock(); var diagRows: [(String, TimeInterval, String)] = []
boundedSrc.setLegDiag { n, b, r in diagLock.lock(); diagRows.append((n, b, r)); diagLock.unlock() }
boundedSrc.bind { $0 = ev(enc: true, ch: true); $0.encoder = { hungLock.lock(); hungStarts += 1; hungLock.unlock(); _ = hungRelease.wait(timeout: .now() + 20); return ExportEncoderDeclaration(linked: true) } }
let t0 = Date(); let d3 = DispatchSemaphore(value: 0); var g3: ExportCapability?
boundedSrc.refresh { g3 = $0; d3.signal() }
req(d3.wait(timeout: .now() + 5) == .success, "a hung encoder reader still delivers")
req(Date().timeIntervalSince(t0) < 3, "delivery comes within the bound, not at the reader's pace")
req(g3?.encoderLinked.isPresent == false && g3?.encoderLinked.reason?.contains("did not answer") == true, "the hung leg reads a typed absent with its reason")
req(g3?.frameSealChannel.isPresent == true, "the other leg still answers")
req(g3?.startCapable == false, "a hung leg is never start capable")
let d4 = DispatchSemaphore(value: 0); var g4: ExportCapability?
boundedSrc.refresh { g4 = $0; d4.signal() }
req(d4.wait(timeout: .now() + 5) == .success, "a second refresh while the reader is still hung delivers")
hungLock.lock(); let startsWhileHung = hungStarts; hungLock.unlock()
req(startsWhileHung == 1, "no second read is stacked behind a hung one")
req(g4?.encoderLinked.reason?.contains("has not finished") == true, "the skipped read says why")
diagLock.lock(); let rows = diagRows; diagLock.unlock()
req(rows.count == 2 && rows.allSatisfy { $0.0 == "encoder" && $0.1 == 0.5 } && rows[0].2.contains("did not answer") && rows[1].2.contains("has not finished"), "each unanswered leg logs one diag row: name, bound, reason")
hungRelease.signal()
Thread.sleep(forTimeInterval: 0.3)
let d5 = DispatchSemaphore(value: 0); var g5: ExportCapability?
boundedSrc.refresh { g5 = $0; d5.signal() }
req(d5.wait(timeout: .now() + 5) == .success && g5?.startCapable == true, "once the reader returned, the next refresh reads it again and is start capable")
print("PASS export capability derivation")
