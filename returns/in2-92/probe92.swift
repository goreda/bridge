import Foundation
import GorAVSubtitles
// in2-92: parse each probes/*.vtt with VTTParser.parseDocument (module = LATEST + in2-89 after/VTTParser). Prints id | outcome | summary.
let dir = CommandLine.arguments[1]
let ids = (try! String(contentsOfFile: dir + "/index.tsv", encoding: .utf8)).split(separator: "\n").map { String($0.split(separator: "\t")[0]) }
for id in ids {
    let data = FileManager.default.contents(atPath: "\(dir)/\(id).vtt")!
    let text = String(decoding: data, as: UTF8.self)
    do { let d = try VTTParser.parseDocument(text)
        let rg = d.regions.map { "{id=\($0.id) w=\($0.width.map { String($0) } ?? "-") l=\($0.lines.map { String($0) } ?? "-") ra=\($0.regionAnchor.map { "\($0.x),\($0.y)" } ?? "-") va=\($0.viewportAnchor.map { "\($0.x),\($0.y)" } ?? "-") up=\($0.scrollUp)}" }.joined()
        print("\(id) | LOAD | cues=\(d.cues.count) regions=\(d.regions.count)\(rg) cueRegion=\(d.cueInfo.map { $0.settings.region ?? "-" }) lines=\(d.cues.map { $0.lines.count })")
    } catch { print("\(id) | REFUSE | \(error)") }
}
