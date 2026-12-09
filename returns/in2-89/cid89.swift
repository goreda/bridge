import Foundation
import GorAVSubtitles
// in2-89: contentID (SubtitlePlanContentID.compute over the parsed cues, as a vtt Track would give) per file. Usage: cid89 <dir> ; prints "file | OK n=<cues> cid=<hex> | ERR <e>".
let dir = CommandLine.arguments[1]
for f in (try! FileManager.default.contentsOfDirectory(atPath: dir)).sorted() where f.hasSuffix(".vtt") {
    let text = String(data: FileManager.default.contents(atPath: dir + "/" + f)!, encoding: .utf8)!
    switch VTTParser.parse(text) {
    case .success(let c): print("\(f) | OK n=\(c.count) cid=\(String(SubtitlePlanContentID.compute(cues: c, styles: [], playResX: nil, playResY: nil, unsupportedOverrides: [], skippedStyles: []), radix: 16))")
    case .failure(let e): print("\(f) | ERR \(e)") }
}
