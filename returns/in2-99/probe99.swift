import Foundation
import GorAVSubtitles
// in2-99: where a .vtt stops today. Module = stack 2 (subtitle files used here are identical to LATEST).
let d = CommandLine.arguments[1]
do { _ = try SubtitleTrack.load(path: d + "/movie.vtt"); print("P1 load .vtt: LOADED") } catch { print("P1 load .vtt: \(error)") }
print("P2 AutoLoad.extensions: \(SubtitleAutoLoad.extensions.sorted())")
print("P3 discover next to movie.mkv: \(SubtitleAutoLoad.discover(forVideoPath: d + "/movie.mkv").map { $0.path.split(separator: "/").last! })")
let c = SubtitleSidecarCandidate(path: "/x/movie.vtt", tag: nil, format: "vtt")!
print("P4 plan.select(.auto) with a vtt candidate: \(SubtitleSidecarPlan.select(.auto, from: [c]))")
print("P5 plan.select(.path) with a vtt candidate: \(SubtitleSidecarPlan.select(.path("/x/movie.vtt"), from: [c]))")
print("P6 plan.select(.tag) with tagged vtt: \(SubtitleSidecarPlan.select(.tag("en"), from: [SubtitleSidecarCandidate(path: "/x/movie.en.vtt", tag: "en", format: "vtt")!]))")
let doc = try! VTTParser.parseDocument(String(decoding: FileManager.default.contents(atPath: d + "/movie.vtt")!, as: UTF8.self))
print("P7 VTTParser cue text keeps tags: \(doc.cues.map { $0.lines })")
let t = SubtitleTrack.Track(format: "vtt", cues: doc.cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
var ctl = SubtitleController(); ctl.selectPrimary(t); print("P8 controller takes a Track with format vtt: primary format = \(ctl.primary?.format ?? "nil")")
