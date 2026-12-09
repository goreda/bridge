import Foundation
// in2-106: per file, VTTParser.parseDocument result plus contentID over doc.cues (the same call cid89 uses).
let dir = CommandLine.arguments[1]
for f in (try! FileManager.default.contentsOfDirectory(atPath: dir)).sorted() where f.hasSuffix(".vtt") {
    let text = String(data: FileManager.default.contents(atPath: dir + "/" + f)!, encoding: .utf8)!
    do {
        let d = try VTTParser.parseDocument(text)
        let cid = String(SubtitlePlanContentID.compute(cues: d.cues, styles: [], playResX: nil, playResY: nil, unsupportedOverrides: [], skippedStyles: []), radix: 16)
        let regs = d.regions.map { "\($0.id.debugDescription):w\($0.width.map { String($0) } ?? "-")" }.joined(separator: ",")
        let refs = d.cueInfo.map { $0.settings.region.map { $0.debugDescription } ?? "nil" }.joined(separator: ",")
        let sk = d.skipped.map { "\($0.kind)" }.joined(separator: ",")
        print("\(f) | LOAD n=\(d.cues.count) cid=\(cid) regions=[\(regs)] cueRegion=[\(refs)] skipped=[\(sk)]")
    } catch { print("\(f) | REFUSE \(error)") }
}
