import Foundation
import GorAVSubtitles
let std = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
func run(_ h: String) {
    let e = EmbeddedCueDecoder(codec: .ass, header: Data(h.utf8)).cues(payload: Data("0,0,Default,,0,0,0,,Hello".utf8), pts: 5, duration: 2)
    print(e.count == 1 ? "cue" : "\(e.count) events")
}
let which = CommandLine.arguments[1]
switch which {
case "A": run("[Events]\n[Fonts]\nfontname: x.ttf\n")        // Events not last, no Format line
case "B": run("[Events]\n[ Events ]\n")                         // strict Events first, loose Events last
case "C": run("[Events]\n" + std + "[Fonts]\nfontname: x\n")
default: break
}
