import Foundation
import GorAVSubtitles
// in2-88: one generated .vtt per cue-setting value kind, three cues each, settings on cue 1 only. Loaded with VTTParser.
// G = grammar class from the W3C text sections 4.1/4.2 (S = conforming, N = not conforming).
// P = what the spec's parsing algorithm (section 6.1 "WebVTT cue timings and settings parsing") does: cue kept, setting applied or ignored.
// Source: w3c/webvtt index.bs (ED), see REPORT. Rule quotes are in REPORT / rules table.
let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "files"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
struct K { let id: String; let g: String; let p: String; let what: String; let settings: String; let header: String }
nonisolated(unsafe) var ks: [K] = []
func add(_ id: String, _ g: String, _ p: String, _ what: String, _ settings: String, header: String = "WEBVTT\n\n") { ks.append(K(id: id, g: g, p: p, what: what, settings: settings, header: header)) }
let reg = "WEBVTT\n\nREGION\nid:fred\nwidth:40%\nlines:3\nregionanchor:0%,100%\nviewportanchor:10%,90%\nscroll:up\n\n"
// vertical
add("M01", "S", "applied", "vertical:rl", " vertical:rl")
add("M02", "S", "applied", "vertical:lr", " vertical:lr")
add("M03", "N", "ignored", "vertical:foo (value not rl or lr)", " vertical:foo")
add("M04", "N", "ignored", "vertical:RL (case)", " vertical:RL")
// line
add("M05", "S", "applied", "line:0 (line number)", " line:0")
add("M06", "S", "applied", "line:5", " line:5")
add("M07", "S", "applied", "line:-1 (negative line number)", " line:-1")
add("M08", "S", "applied", "line:50% (percentage, snap-to-lines false)", " line:50%")
add("M09", "S", "applied", "line:100% (upper edge)", " line:100%")
add("M10", "S", "applied", "line:50.5% (decimal percentage)", " line:50.5%")
add("M11", "S", "applied", "line:1,start", " line:1,start")
add("M12", "S", "applied", "line:1,center", " line:1,center")
add("M13", "S", "applied", "line:1,end", " line:1,end")
add("M14", "S", "applied", "line:50%,end (percentage with alignment)", " line:50%,end")
add("M15", "N", "ignored", "line:1,middle (bad alignment word)", " line:1,middle")
add("M16", "N", "number applied", "line:1.5 (decimal line number, no percent)", " line:1.5")
add("M17", "N", "ignored", "line:150% (over 100)", " line:150%")
add("M18", "N", "ignored", "line:-5% (signed percentage)", " line:-5%")
add("M19", "N", "ignored", "line:auto", " line:auto")
// position
add("M20", "S", "applied", "position:0%", " position:0%")
add("M21", "S", "applied", "position:50%", " position:50%")
add("M22", "S", "applied", "position:100%", " position:100%")
add("M23", "S", "applied", "position:50%,line-left", " position:50%,line-left")
add("M24", "S", "applied", "position:50%,center", " position:50%,center")
add("M25", "S", "applied", "position:50%,line-right", " position:50%,line-right")
add("M26", "N", "ignored", "position:50 (no percent sign)", " position:50")
add("M27", "N", "ignored", "position:50%,left (bad alignment word)", " position:50%,left")
add("M28", "N", "ignored", "position:101%", " position:101%")
add("M29", "N", "ignored", "position:auto", " position:auto")
// size
add("M30", "S", "applied", "size:0%", " size:0%")
add("M31", "S", "applied", "size:100%", " size:100%")
add("M32", "S", "applied", "size:50.5%", " size:50.5%")
add("M33", "N", "ignored", "size:100 (no percent sign)", " size:100")
add("M34", "N", "ignored", "size:101%", " size:101%")
// align
add("M35", "S", "applied", "align:start", " align:start")
add("M36", "S", "applied", "align:center", " align:center")
add("M37", "S", "applied", "align:end", " align:end")
add("M38", "S", "applied", "align:left", " align:left")
add("M39", "S", "applied", "align:right", " align:right")
add("M40", "N", "ignored", "align:middle", " align:middle")
add("M41", "N", "ignored", "align:Left (case)", " align:Left")
// region
add("M42", "S", "applied", "region:fred with REGION fred defined", " region:fred", header: reg)
add("M43", "S?", "region null", "region:nosuch (no REGION defines it; no rule found that forbids it)", " region:nosuch")
// lists, names, separators
add("M44", "S", "applied", "all six settings in one list", " vertical:lr line:2,end position:10%,center size:80% align:right region:fred", header: reg)
add("M45", "S", "applied", "settings separated by tabs and several spaces", " \tline:3 \t  align:start\tsize:90%")
add("M46", "S", "ignored", "unknown setting name foo:bar (name is any string)", " foo:bar")
add("M47", "N", "last wins", "duplicate setting align:start align:end", " align:start align:end")
add("M48", "N", "ignored", "empty value align:", " align:")
add("M49", "N", "ignored", "token without a colon (foo)", " foo")
add("M50", "N", "ignored", "colon first (:bar)", " :bar")
add("M51", "S", "n/a", "spaces after the timing line and an empty settings list", "   ")
var counts: [String: [String: Int]] = [:]
print("id | G | spec parse | what | VTTParser")
for k in ks {
    let body = "\(k.header)00:01.000 --> 00:02.000\(k.settings)\none\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n"
    let path = "\(outDir)/\(k.id).vtt"
    try! body.write(toFile: path, atomically: true, encoding: .utf8)
    let text = String(data: FileManager.default.contents(atPath: path)!, encoding: .utf8)!
    var res = ""
    switch VTTParser.parse(text) {
    case .failure(let e): res = "REFUSED \(e)"
    case .success(let cues): res = (cues.count == 3 && cues[0].startSeconds == 1 && cues[0].endSeconds == 2 && cues[0].lines == ["one"] && cues[2].lines == ["three"]) ? "LOADS" : "LOADS-CHANGED n=\(cues.count)"
    }
    let kind = res.hasPrefix("REFUSED") ? "REFUSED" : res.hasPrefix("LOADS-CHANGED") ? "CHANGED" : "LOADS"
    counts[k.g, default: [:]][kind, default: 0] += 1
    print("\(k.id) | \(k.g) | \(k.p) | \(k.what) | \(res)")
}
print("FILES=\(ks.count)")
for g in ["S", "S?", "N"] { print("group \(g): \(counts[g, default: [:]].sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " "))") }
