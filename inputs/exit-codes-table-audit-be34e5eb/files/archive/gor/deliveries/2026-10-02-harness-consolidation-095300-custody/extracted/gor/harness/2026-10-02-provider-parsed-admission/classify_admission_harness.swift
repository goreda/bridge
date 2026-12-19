// gor harness: provider parsed admission (CDPSession.classifyURL)
// UNCOMPILED. Run: swiftc -O classify_admission_harness.swift -o h && ./h   (exit 0 = pass, 1 = fail)
// Model only: no browser, no network, no provider calls. Separate from the TransferResolver.captureURL archive gate.
import Foundation

enum Link: Equatable {
    case transferIt
    case transferItFolder(String, String)
    case mega(String, String)
    case megaFolder(String, String)
    case megaFile(String, String)
    case gofile(String)
    case gofileFolder(String)
    case gofileDirect(String)
    case driveFile(String)
    case driveFolder(String)
    case pixeldrain(String)
    case archiveProfile(String)
    case archiveItem(String)
}

// ---- OLD: verbatim logic of CDPSession.classifyURL (substring admission) ----
func classifyOld(_ url: String) -> Link? {
    if url.hasPrefix("mega-folder::") {
        let p = url.components(separatedBy: "::")
        return .megaFolder(p.count > 1 ? p[1] : "", p.count > 2 ? p[2] : "")
    }
    if url.contains("mega.nz/folder/") {
        let a = url.components(separatedBy: "mega.nz/folder/").last ?? ""
        let id = a.components(separatedBy: "#").first?.components(separatedBy: "/").first ?? ""
        let key = a.contains("#") ? (a.components(separatedBy: "#").last ?? "") : ""
        return .mega(id, key)
    }
    if url.contains("mega.nz/file/") {
        let a = url.components(separatedBy: "mega.nz/file/").last ?? ""
        let h = a.components(separatedBy: "#").first?.components(separatedBy: "/").first ?? ""
        let key = a.contains("#") ? (a.components(separatedBy: "#").last ?? "") : ""
        return .megaFile(h, key)
    }
    if url.hasPrefix("transferit-folder::") {
        let p = url.components(separatedBy: "::")
        return .transferItFolder(p.count > 1 ? p[1] : "", p.count > 2 ? p[2] : "")
    }
    if url.contains("transfer.it") { return .transferIt }
    if url.hasPrefix("gofile-folder::") {
        let p = url.components(separatedBy: "::")
        return .gofileFolder(p.count > 1 ? p[1] : "")
    }
    if url.hasPrefix("gofile-direct::") { return .gofileDirect(url) }
    if url.contains("gofile.io/download/") || url.contains(".gofile.io/") { return .gofile("") }
    if url.contains("gofile.io/d/") {
        return .gofile(url.components(separatedBy: "gofile.io/d/").last?.split(separator: "/").first.map(String.init) ?? "")
    }
    if url.contains("drive.google.com/file/d/") {
        return .driveFile(url.components(separatedBy: "/file/d/").last?.split(separator: "/").first.map(String.init) ?? "")
    }
    if url.contains("drive.google.com/drive/folders/") {
        return .driveFolder(url.components(separatedBy: "/drive/folders/").last?.split(separator: "/").first.map(String.init) ?? "")
    }
    if url.contains("drive.google.com/uc?export=download") { return .driveFile("") }
    if url.contains("drive.usercontent.google.com/download") {
        if let r = url.range(of: "id=") {
            return .driveFile(String(url[r.upperBound...]).components(separatedBy: "&").first ?? "")
        }
        return .driveFile("")
    }
    if url.contains("pixeldrain.com/u/") {
        return .pixeldrain(url.components(separatedBy: "/u/").last?.components(separatedBy: "?").first ?? "")
    }
    if url.contains("pixeldrain.com/api/file/") {
        return .pixeldrain(url.components(separatedBy: "/api/file/").last?.components(separatedBy: "?").first ?? "")
    }
    if url.contains("archive.org/details/@") {
        let u = url.components(separatedBy: "archive.org/details/@").last?.components(separatedBy: "/").first?.components(separatedBy: "?").first ?? ""
        return u.isEmpty ? nil : .archiveProfile(u)
    }
    if url.contains("archive.org/download/") {
        let i = url.components(separatedBy: "archive.org/download/").last?.components(separatedBy: "/").first?.components(separatedBy: "?").first ?? ""
        return i.isEmpty ? nil : .archiveItem(i)
    }
    return nil
}

// ---- NEW: parsed admission. Drop-in body for CDPSession.classifyURL ----
func classifyNew(_ url: String) -> Link? {
    // Internal protocols: unchanged, validated first, exact-case prefix (never reachable from a web URL: scheme is not http/https).
    if url.hasPrefix("mega-folder::") {
        let p = url.components(separatedBy: "::")
        return .megaFolder(p.count > 1 ? p[1] : "", p.count > 2 ? p[2] : "")
    }
    if url.hasPrefix("transferit-folder::") {
        let p = url.components(separatedBy: "::")
        return .transferItFolder(p.count > 1 ? p[1] : "", p.count > 2 ? p[2] : "")
    }
    if url.hasPrefix("gofile-folder::") {
        let p = url.components(separatedBy: "::")
        return .gofileFolder(p.count > 1 ? p[1] : "")
    }
    if url.hasPrefix("gofile-direct::") { return .gofileDirect(url) }

    // External: real scheme + real host only.
    guard let c = URLComponents(string: url.trimmingCharacters(in: .whitespacesAndNewlines)),
          let scheme = c.scheme?.lowercased(), scheme == "http" || scheme == "https",
          c.user == nil, c.password == nil,
          var host = c.host?.lowercased(), !host.isEmpty else { return nil }
    if host.hasSuffix(".") { host.removeLast() }
    let path = c.percentEncodedPath
    let segs = path.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
    func isHost(_ names: String...) -> Bool { names.contains(host) }
    func isSub(of root: String) -> Bool { host == root || host.hasSuffix("." + root) }
    func query(_ name: String) -> String? { c.queryItems?.first(where: { $0.name == name })?.value }
    let frag = c.fragment ?? ""
    func after(_ prefix: [String]) -> String? {   // first path segment after a fixed leading path
        guard segs.count > prefix.count, Array(segs.prefix(prefix.count)) == prefix else { return nil }
        return segs[prefix.count]
    }

    if isHost("mega.nz", "www.mega.nz") {
        if let id = after(["folder"]) { return .mega(id, frag) }
        if let h = after(["file"]) { return .megaFile(h, frag) }
        return nil
    }
    if isHost("transfer.it", "www.transfer.it") { return .transferIt }
    if isSub(of: "gofile.io") {
        if host != "gofile.io" { return .gofile("") }             // storeN.gofile.io/...
        if segs.first == "download" { return .gofile("") }
        if let id = after(["d"]) { return .gofile(id) }
        return nil
    }
    if isHost("drive.google.com") {
        if let id = after(["file", "d"]) { return .driveFile(id) }
        if let id = after(["drive", "folders"]) { return .driveFolder(id) }
        if segs == ["uc"], query("export") == "download" { return .driveFile("") }
        return nil
    }
    if isHost("drive.usercontent.google.com"), segs.first == "download" {
        return .driveFile(query("id") ?? "")
    }
    if isHost("pixeldrain.com", "www.pixeldrain.com") {
        if let id = after(["u"]) { return .pixeldrain(id) }
        if let id = after(["api", "file"]) { return .pixeldrain(id) }
        return nil
    }
    if isHost("archive.org", "www.archive.org") {
        if segs.count >= 2, segs[0] == "details", segs[1].hasPrefix("@") {
            let u = String(segs[1].dropFirst())
            return u.isEmpty ? nil : .archiveProfile(u)
        }
        if let id = after(["download"]), !id.isEmpty { return .archiveItem(id) }
        return nil
    }
    return nil
}

// ---- Cases ----
struct Case { let name: String; let url: String; let expect: Link?; let oldShouldMisroute: Bool }
let cases: [Case] = [
  // 11 valid/unknown routes: new == expected, ID identical to old where old routed
  Case(name: "mega folder",        url: "https://mega.nz/folder/AbC123#KeY_9",              expect: .mega("AbC123", "KeY_9"), oldShouldMisroute: false),
  Case(name: "mega file",          url: "https://mega.nz/file/Hnd77#FKey",                  expect: .megaFile("Hnd77", "FKey"), oldShouldMisroute: false),
  Case(name: "transfer.it",        url: "https://transfer.it/t/xyz",                        expect: .transferIt, oldShouldMisroute: false),
  Case(name: "gofile folder",      url: "https://gofile.io/d/aBcD12",                       expect: .gofile("aBcD12"), oldShouldMisroute: false),
  Case(name: "gofile store dl",    url: "https://store3.gofile.io/download/web/id/f.mkv",   expect: .gofile(""), oldShouldMisroute: false),
  Case(name: "drive file",         url: "https://drive.google.com/file/d/1AbC_x/view",      expect: .driveFile("1AbC_x"), oldShouldMisroute: false),
  Case(name: "drive folder",       url: "https://drive.google.com/drive/folders/1Fold", expect: .driveFolder("1Fold"), oldShouldMisroute: false),
  Case(name: "drive usercontent",  url: "https://drive.usercontent.google.com/download?id=1Zed&export=download", expect: .driveFile("1Zed"), oldShouldMisroute: false),
  Case(name: "pixeldrain",         url: "https://pixeldrain.com/u/Pd9x?x=1",                expect: .pixeldrain("Pd9x"), oldShouldMisroute: false),
  Case(name: "archive item",       url: "https://archive.org/download/some_item/file.mp4",  expect: .archiveItem("some_item"), oldShouldMisroute: false),
  Case(name: "unknown host",       url: "https://example.com/video.mp4",                    expect: nil, oldShouldMisroute: false),
  // internal protocols preserved
  Case(name: "internal mega-folder", url: "mega-folder::https://mega.nz/folder/Q#K::h1",    expect: .megaFolder("https://mega.nz/folder/Q#K", "h1"), oldShouldMisroute: false),
  Case(name: "internal gofile-direct", url: "gofile-direct::https://store1.gofile.io/download/x", expect: .gofileDirect("gofile-direct::https://store1.gofile.io/download/x"), oldShouldMisroute: false),
  // off-host lookalikes: must be nil (old misroutes)
  Case(name: "lookalike transfer in query", url: "https://unrelated.invalid/?next=https://transfer.it/share", expect: nil, oldShouldMisroute: true),
  Case(name: "lookalike archive in path",   url: "https://unrelated.invalid/archive.org/download/evil/x",   expect: nil, oldShouldMisroute: true),
  Case(name: "lookalike mega in path",      url: "https://unrelated.invalid/mega.nz/folder/ID#K",           expect: nil, oldShouldMisroute: true),
  Case(name: "suffix host notmega.nz",      url: "https://notmega.nz/folder/ID#K",                          expect: nil, oldShouldMisroute: true),
  Case(name: "suffix host evilgofile.io",   url: "https://evilgofile.io/d/abc",                             expect: nil, oldShouldMisroute: true),
  Case(name: "userinfo trick",              url: "https://mega.nz@unrelated.invalid/folder/ID#K",           expect: nil, oldShouldMisroute: false),
  Case(name: "drive lookalike",             url: "https://unrelated.invalid/?u=drive.google.com/file/d/ID/view", expect: nil, oldShouldMisroute: true),
  Case(name: "pixeldrain lookalike",        url: "https://unrelated.invalid/pixeldrain.com/u/ID",           expect: nil, oldShouldMisroute: true),
  Case(name: "bad scheme",                  url: "ftp://mega.nz/folder/ID#K",                               expect: nil, oldShouldMisroute: true),
  Case(name: "javascript scheme",           url: "javascript:void('transfer.it')",                          expect: nil, oldShouldMisroute: true),
  // precedence: host decides, not first substring
  Case(name: "precedence transfer host, mega in query", url: "https://transfer.it/t/x?u=https://mega.nz/folder/A#K", expect: .transferIt, oldShouldMisroute: true),
  Case(name: "precedence mega host, transfer in query", url: "https://mega.nz/folder/RealId#K?r=transfer.it",         expect: .mega("RealId", "K?r=transfer.it"), oldShouldMisroute: false),
  // uppercase host: real provider must route (old case-sensitive misses)
  Case(name: "uppercase host mega",         url: "HTTPS://MEGA.NZ/folder/UpId#K",                           expect: .mega("UpId", "K"), oldShouldMisroute: true),
  Case(name: "uppercase host archive",      url: "https://WWW.Archive.ORG/download/Item_1/f",               expect: .archiveItem("Item_1"), oldShouldMisroute: true),
]

var fail = 0, misroutes = 0
for c in cases {
    let n = classifyNew(c.url), o = classifyOld(c.url)
    let okNew = (n == c.expect)
    let oldBad = (o != c.expect)
    if oldBad { misroutes += 1 }
    if !okNew { fail += 1 }
    let tag = okNew ? "PASS" : "FAIL"
    print("\(tag) \(c.name): new=\(String(describing: n)) old=\(String(describing: o))\(oldBad ? "  [old differs from expected]" : "")")
    // model expectation: harness must show old misroute for flagged cases
    if c.oldShouldMisroute != oldBad {
        print("FAIL \(c.name): model expected old misroute=\(c.oldShouldMisroute) got \(oldBad)"); fail += 1
    }
}
// invariant: valid real-provider IDs identical to old
for c in cases where !c.oldShouldMisroute && c.expect != nil {
    if classifyOld(c.url) != classifyNew(c.url) { print("FAIL ID drift: \(c.name)"); fail += 1 }
}
print("old misroutes shown: \(misroutes) / \(cases.count); failures: \(fail)")
exit(fail == 0 ? 0 : 1)

