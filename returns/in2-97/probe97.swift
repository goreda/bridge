import Foundation
import GorAVSubtitles
// in2-97: parse each probes/*.vtt with VTTParser.parseDocument; print id | LOAD dump or REFUSE error.
let dir = CommandLine.arguments[1]
let ids = (try! String(contentsOfFile: dir + "/index.tsv", encoding: .utf8)).split(separator: "\n").map { String($0.split(separator: "\t")[0]) }
func f(_ d: Double?) -> String { d.map { String($0) } ?? "-" }
for id in ids {
    let data = FileManager.default.contents(atPath: "\(dir)/\(id).vtt")!
    let text = String(decoding: data, as: UTF8.self)
    do { let d = try VTTParser.parseDocument(text)
        let rg = d.regions.map { "{id=\($0.id) w=\(f($0.width)) l=\($0.lines.map { String($0) } ?? "-") ra=\($0.regionAnchor.map { "\($0.x),\($0.y)" } ?? "-") va=\($0.viewportAnchor.map { "\($0.x),\($0.y)" } ?? "-") up=\($0.scrollUp)}" }.joined()
        let cid = SubtitlePlanContentID.compute(cues: d.cues, styles: [], playResX: nil, playResY: nil, unsupportedOverrides: [], skippedStyles: [])
        let cues = d.cues.map { "\($0.startSeconds)-\($0.endSeconds)\($0.lines)" }.joined(separator: ";")
        print("\(id) | LOAD | cid=\(String(cid, radix: 16)) cues=\(d.cues.count) \(cues) regions=\(d.regions.count)\(rg) cueRegion=\(d.cueInfo.map { $0.settings.region ?? "-" }) line=\(d.cueInfo.map { String(describing: $0.settings.line) })")
    } catch { print("\(id) | REFUSE | \(error)") }
}
