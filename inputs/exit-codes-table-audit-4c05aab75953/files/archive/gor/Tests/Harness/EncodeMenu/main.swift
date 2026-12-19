// Linux standalone check of the one-page encode menu model (Export/UI.swift): layout, labels, sync. Mirrors Tests/gorTests/ExportMenuChecks.
// Run: sh run.sh (swiftc over ExportMenu.swift + ExportProfile.swift + ExportSettings.swift; no AppKit, no XCTest).
import Foundation
var failed = 0, passed = 0
func check(_ n: String, _ c: Bool) { if c { passed += 1 } else { failed += 1; print("FAIL: \(n)") } }
let route = ExportEncodeRoute.unavailable(reason: "no accepted encode route")
func model(_ p: ExportProfile = ExportProfile(), hdr: Bool? = nil) -> ExportMenu { ExportMenu(profile: p, sourceHDR: hdr, encodeRoute: route) }

let m = model(ExportProfile(codec: .x264, quality: .crf(12), resolution: .source), hdr: true)
let rows = m.settingsRows
check("parent row title encode", rows.first?.title == "encode" && rows.first?.kind == .settingsSubmenu && rows.first?.tag == 7414)
let page = Array(rows.dropFirst())
check("page starts export, separator, heading, x264", page.prefix(4).map { $0.title } == ["export", "", "settings", "x264"])
check("page kinds", page.prefix(4).map { $0.kind } == [.action, .separator, .heading, .option])
check("export row tag 7403", page.first?.tag == 7403)
check("heading dimmed + tagged", page[2].isEnabled == false && page[2].tag == 7415)
check("separator tags", rows.filter { $0.kind == .separator }.map { $0.tag } == [7411, 7412, 7413])
check("option order", rows.filter { $0.kind == .option }.map { $0.title } == ["x264", "x265", "source", "480p", "720p", "1080p", "1440p", "2160p", "gor", "crf 12", "crf 14", "crf 16", "crf 18", "crf 20", "crf 22"])
check("no archive wording", !rows.contains { $0.title.lowercased().contains("archive") })
check("all labels lowercase", rows.allSatisfy { $0.title == $0.title.lowercased() })
check("separator positions: after export, before resolution, before quality",
      page.enumerated().filter { $0.element.kind == .separator }.map { $0.offset } == [1, 5, 12])
check("row count", rows.count == 1 + 1 + 1 + 1 + 2 + 1 + 6 + 1 + 7)
let x264 = rows.first { $0.representedValue == "codec.x264" }
check("x264 stays checked, disabled under HDR", x264?.isChecked == true && x264?.isEnabled == false && x264?.disabledReason == "x264 is 8-bit and is disabled for HDR sources")
check("x265 enabled unchecked", rows.first { $0.representedValue == "codec.x265" }.map { !$0.isChecked && $0.isEnabled } == true)
check("crf12 checked titled crf 12", rows.first { $0.representedValue == "quality.crf12" }.map { $0.isChecked && $0.title == "crf 12" } == true)
check("source checked", rows.first { $0.representedValue == "resolution.source" }.map { $0.isChecked && $0.title == "source" } == true)
let unknown = model(ExportProfile(codec: .x264, quality: .gor, resolution: .source), hdr: nil).settingsRows.first { $0.representedValue == "codec.x264" }
check("HDR unknown leaves x264 selectable", unknown?.isEnabled == true && unknown?.isChecked == true)
check("action disabled without route", !m.actionRow.isEnabled && m.actionRow.title == "export" && m.actionRow.disabledReason == "export is not available: no accepted encode route")
check("post route gate unknown", ExportMenu.postRouteDisabledReason(sourceHDR: nil, profile: ExportProfile()) == "Source HDR state is unknown")
check("titles", ExportMenu.qualityTitle(.gor) == "gor" && ExportMenu.qualityTitle(.crf(22)) == "crf 22" && ExportMenu.resolutionTitle(.p1080) == "1080p")

// sync
func counts(_ s: [ExportMenu.SurfaceItem]) -> (Int, Int) { (s.filter { $0.tag == 7403 }.count, s.filter { $0.tag == 7414 }.count) }
let other = ExportMenu.SurfaceItem(tag: 100, title: "other")
let once = ExportMenu.sync(surface: [other], with: model())
let twice = ExportMenu.sync(surface: once, with: model())
check("sync idempotent", once == twice)
check("one encode item, no top-level action", counts(twice) == (0, 1))
check("unrelated item first, untouched", twice.first == other)
check("encode item title and first page row", twice.first { $0.tag == 7414 }?.title == "encode" && twice.first { $0.tag == 7414 }?.submenu?.first?.title == "export")
let dirty: [ExportMenu.SurfaceItem] = [.init(tag: 0, title: "fullscreen"), .init(tag: 7403, title: "Export As Seen"), .init(tag: 7403, title: "Export As Seen"),
    .init(tag: 7414, title: "Export Settings", submenu: []), .init(tag: 7414, title: "Export Settings", submenu: [])]
let cleaned = ExportMenu.sync(surface: dirty, with: model())
check("legacy action rows + duplicates removed", counts(cleaned) == (0, 1) && cleaned.first?.title == "fullscreen" && cleaned.count == 2)
check("legacy settings title replaced by encode", cleaned.last?.title == "encode")
let b = model(ExportProfile(codec: .x264, quality: .crf(20), resolution: .p720))
let synced = ExportMenu.sync(surface: ExportMenu.sync(surface: [], with: model(ExportProfile(codec: .x265, quality: .gor, resolution: .source))), with: b)
let sub = synced.first { $0.tag == 7414 }?.submenu ?? []
check("state sync follows fresh model", sub.first { $0.representedValue == "codec.x264" }?.isChecked == true && sub.first { $0.representedValue == "codec.x265" }?.isChecked == false && sub.first { $0.representedValue == "quality.crf20" }?.isChecked == true)
check("separators keep tags in sync", sub.filter { $0.isSeparator }.map { $0.tag } == [7411, 7412, 7413])
check("sync fixpoint", ExportMenu.sync(surface: synced, with: b) == synced)
check("owned/legacy tags", ExportMenu.ownedSurfaceTags == [7403, 7414] && ExportMenu.legacySurfaceTags == [7403])
print("\(passed) passed, \(failed) failed"); exit(failed == 0 ? 0 : 1)
