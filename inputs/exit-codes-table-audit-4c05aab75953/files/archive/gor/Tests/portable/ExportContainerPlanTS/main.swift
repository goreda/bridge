// portable/main.swift
// ExportContainerPlanTS portable check: one planner/backend route for TS-family output (planner refuses ts/m2ts/mts with a typed ExportRefusal before encode) plus the surrounding planner table behavior (mkv keep, mp4 keep, mkv fallback, unresolved refusal) of ExportMuxPlan + ExportContainerPlan extracted verbatim from the real Export/Job.swift by run.sh. Linux headless; not native, no product code.
// Uses: Foundation
// Engine: none
import Foundation

var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
func src(_ ext: String, _ streams: [ExportSourceStream]) -> ExportSource { ExportSource(ext: ext, streams: streams) }
func audio(_ c: String) -> ExportSourceStream { ExportSourceStream(kind: .audio, codec: c) }
func sub(_ c: String) -> ExportSourceStream { ExportSourceStream(kind: .subtitle, codec: c) }

// TS-family: refused at the planner with the typed refusal, whatever the streams
for ext in ["ts", "m2ts", "mts"] {
    do { _ = try ExportContainerPlan.plan(source: src(ext, [audio("aac")]), codec: .x264); check(false, "\(ext) must be refused") }
    catch ExportRefusal.muxUnresolved(let m) { check(m.contains("TS-family") && m.contains("mpegts"), "\(ext) typed refusal names the missing muxer") }
    catch { check(false, "\(ext) wrong refusal type") }
}
// even an empty stream list refuses: the refusal precedes stream checks
do { _ = try ExportContainerPlan.plan(source: src("ts", []), codec: .x264); check(false, "empty ts must be refused") } catch { check(true, "empty ts refused") }

// unchanged lanes: same-container keep
let mkv = try! ExportContainerPlan.plan(source: src("mkv", [audio("flac"), sub("ass")]), codec: .x264)
check(mkv.ext == "mkv" && !mkv.fellBackToMKV && mkv.reason == nil, "mkv keep")
let mp4 = try! ExportContainerPlan.plan(source: src("mp4", [audio("aac"), sub("mov_text")]), codec: .x264)
check(mp4.ext == "mp4" && !mp4.fellBackToMKV, "mp4 keep")

// unchanged lanes: mkv fallback with the reason, unresolved refusal otherwise
let fb = try! ExportContainerPlan.plan(source: src("mp4", [sub("ass")]), codec: .x264)
check(fb.ext == "mkv" && fb.fellBackToMKV && (fb.reason ?? "").contains("ass"), "mp4-with-ass falls back to mkv")
let avi = try! ExportContainerPlan.plan(source: src("avi", [audio("aac")]), codec: .x264)
check(avi.ext == "mkv" && avi.fellBackToMKV && (avi.reason ?? "").contains("not handled by the planner"), "unknown container falls back to mkv")
do { _ = try ExportContainerPlan.plan(source: src("mkv", [ExportSourceStream(kind: .data, codec: "bin_data")]), codec: .x264); check(false, "data stream must be refused") } catch { check(true, "data stream refused") }

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
