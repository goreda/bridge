import Foundation
import GorAVSubtitles
let std = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
let hs = ["plain": "Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,old\n", "space": " Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,old\n", "tab": "\tDialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,old\n"]
for k in ["plain","space","tab"] {
  let h = "[Script Info]\nScriptType: v4.00+\n\n[Events]\n" + std + hs[k]!
  let e = EmbeddedCueDecoder(codec: .ass, header: Data(h.utf8)).cues(payload: Data("0,0,Default,,0,0,0,,Hello".utf8), pts: 5, duration: 2)
  print("header row \(k): \(e.count) event(s)")
}
