import Foundation
import GorAVSubtitles
func run(_ h: String, _ p: String) {
    let e = EmbeddedCueDecoder(codec: .ass, header: Data(("[Events]\n" + h).utf8)).cues(payload: Data(p.utf8), pts: 5, duration: 2)
    if case .appeared(_, _, let c)? = e.first { print("cue lines=\(c.lines) style=\(String(describing: c.styleName))") } else { print("\(e.count) events") }
}
let comma = "0,0,Default,,0,0,0,,Hello, world\\Nsecond line"
let std = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
print("e2c old:"); run("Format: Start, End, Style, Text\nFormat: Start, End, Text, Style\n", comma)
print("e1 old:"); run("Format: Start, End, Style, Text\n" + std, comma)
print("e2 old:"); run(std + "Format: Start, End, Text, Style\n", comma)
