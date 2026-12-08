import Foundation
import GorAVSubtitles
let formats = ["", "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n", "Format: Start, End, Style, Text\n", "Format: Start, End, Text, Style\n", "Format: Start, End, Text, Text\n", "Format: Foo, Bar\n", "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nFormat: Start, End, Style, Text\n", "Format: Start, End, Style, Text\nFormat: Start, End, Text, Style\n"]
let pre = ["", "[Script Info]\nPlayResX: 640\n\n", "[V4+ Styles]\nFormat: Name, Fontname\nStyle: Default,Arial\n\n", "[Script Info]\nTitle: x\n\n[V4+ Styles]\nFormat: Name, Fontname\nStyle: Default,Arial\n\n[Fonts]\nfontname: a.ttf\n\n"]
let post = ["", "\n", "; comment\n", "\n\n", "Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,old\n", "Comment: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,c\n"]
let payloads = ["0,0,Default,,0,0,0,,Hello", "0,0,Default,,0,0,0,,Hello, world\\Nsecond line", "0,0,Default", "1,2,Sign,Bob,1,2,3,fx,{\\an8}Top"]
var n = 0
for p in pre { for f in formats { for q in post { for noNL in [false, true] {
    var h = p + "[Events]\n" + f + q
    if noNL && h.hasSuffix("\n") { h.removeLast() }
    for pl in payloads {
        let e = EmbeddedCueDecoder(codec: .ass, header: Data(h.utf8)).cues(payload: Data(pl.utf8), pts: 5, duration: 2)
        n += 1
        print(e.map { "\($0)" }.joined(separator: "|"))
    }
}}}}
print("CASES \(n)")
