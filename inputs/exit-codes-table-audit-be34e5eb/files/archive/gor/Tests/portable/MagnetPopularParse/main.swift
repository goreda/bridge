// portable/main.swift
// MagnetPopularParse portable check: WT popular-listing parse/merge contract (apibay top100 arm, uindex row tolerance, empty-query merge, seeds sort model, challenge detection) over MagnetNative + support types extracted verbatim from the real Media/MagnetBrowser.swift by run.sh. Linux headless; not native, no product code.
// Uses: Foundation
// Engine: none

var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
func json(_ s: String) -> Any { try! JSONSerialization.jsonObject(with: Data(s.utf8)) }
let H = "0123456789abcdef0123456789abcdef01234567"
let H2 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

// apibay top100 arm
func runAll() {
MagnetNative.skippedRows = [:]
var rows = try! MagnetNative.parse("apibay", json("[{\"id\":\"123\",\"name\":\"Test Movie 2024\",\"info_hash\":\"\(H)\",\"size\":\"1000\",\"seeders\":\"50\",\"added\":\"1700000000\"}]"))
check(rows.count == 1 && rows[0].source == "apibay" && rows[0].title == "Test Movie 2024", "apibay row parsed")
check(rows[0].sizeBytes == 1000 && rows[0].seeds == 50 && rows[0].infoHash == H, "apibay fields")
check(rows[0].magnetUri?.contains("xt=urn:btih:\(H)") == true && rows[0].magnetUri?.contains("dn=") == true, "apibay magnet built")
check(rows[0].uploadedAt == "2023-11-14T22:13:20Z", "apibay epoch to ISO")
rows = try! MagnetNative.parse("apibay", json("[{\"id\":\"0\",\"name\":\"No results returned\",\"info_hash\":\"0000000000000000000000000000000000000000\"}]"))
check(rows.isEmpty, "apibay sentinel means empty, not a row")
check((try? MagnetNative.parse("apibay", json("[{\"id\":\"0\",\"name\":\"Real\",\"info_hash\":\"\(H)\",\"size\":\"1\",\"seeders\":\"1\",\"added\":\"1700000000\"}]"))) == nil, "apibay id 0 refused")
check((try? MagnetNative.parse("apibay", json("[{\"id\":\"5\",\"name\":\"Future\",\"info_hash\":\"\(H)\",\"size\":\"1\",\"seeders\":\"1\",\"added\":\"4102444801\"}]"))) == nil, "apibay future date refused")

// uindex collector arm: dn fallback title, size/seeds claims, tolerant row drop
MagnetNative.skippedRows = [:]
let urows = try! MagnetNative.parse("uindex", json("[{\"magnet\":\"magnet:?xt=urn:btih:\(H)&dn=Test%20Name\",\"title\":\"\",\"size\":\"1.5 GiB\",\"seeds\":\"1234\",\"uploaded\":\"3 days ago\",\"detail\":\"https://uindex.org/details.php?id=1\"},{\"magnet\":\"not a magnet\",\"title\":\"x\"}]"))
check(urows.count == 1 && MagnetNative.skippedRows["uindex"] == 1, "malformed uindex row drops and counts")
check(urows[0].title == "Test Name", "dn fallback title")
check(urows[0].sizeBytes == 1610612736, "GiB is binary")
check(urows[0].seeds == 1234 && urows[0].uploadedAt != nil, "uindex claims and relative date")
check(urows[0].detailUrl == "https://uindex.org/details.php?id=1", "uindex detail kept")
let badRow = try! MagnetNative.parse("uindex", json("[{\"magnet\":\"magnet:?xt=urn:btih:\(H)\",\"title\":\"T\",\"detail\":\"https://evil.example/x\"}]"))
check(badRow[0].detailUrl == "https://uindex.org/", "off-host detail replaced")
let capped = try! MagnetNative.parse("uindex", json("[{\"magnet\":\"magnet:?xt=urn:btih:\(H)\",\"title\":\"T2\",\"seeds\":\"200000\"}]"))
check(capped[0].seeds == nil, "absurd seeds claim dropped, row kept")

// merge: popular (empty query) keeps every row; per (hash, source) keying; claims aggregate
MagnetNative.skippedRows = [:]
let m1 = try! MagnetNative.parse("apibay", json("[{\"id\":\"1\",\"name\":\"Same Film\",\"info_hash\":\"\(H)\",\"size\":\"10\",\"seeders\":\"50\",\"added\":\"1700000000\"}]"))
let m2 = try! MagnetNative.parse("uindex", json("[{\"magnet\":\"magnet:?xt=urn:btih:\(H)&dn=Same%20Film&tr=udp%3A%2F%2Ft\",\"title\":\"Same Film\",\"seeds\":\"1234\"}]"))
let m3 = try! MagnetNative.parse("apibay", json("[{\"id\":\"2\",\"name\":\"Other Film\",\"info_hash\":\"\(H2)\",\"size\":\"20\",\"seeders\":\"3\",\"added\":\"1700000000\"}]"))
let merged = MagnetNative.merge([m1, m2, m3], query: "")
check(merged.count == 3, "popular merge keeps cross-provider rows")
let sameRow = merged.first { $0.source == "uindex" }
check(sameRow?.claims["apibay"] == 50 && sameRow?.claims["uindex"] == 1234, "claims aggregate per source")
check(merged.first { $0.source == "uindex" }?.magnetUri?.contains("tr=") == true, "tracker-carrying uri kept")
let filtered = MagnetNative.merge([m1, m2, m3], query: "same")
check(filtered.count == 2 && filtered.allSatisfy { $0.title == "Same Film" }, "typed query still filters")
let exe = MagnetResult(title: "crack.exe", sizeBytes: 1, seeds: 1, magnetUri: "magnet:?xt=urn:btih:\(H2)", uploadedAt: nil, uploadedLabel: nil, infoHash: H2, source: "apibay", detailUrl: "")
check(MagnetNative.merge([m1, [exe]], query: "").count == 1, "executable title dropped")

// sort model: uindex first, verified beats claims
check(MagnetNative.sourceRank("uindex") == 0 && MagnetNative.sourceRank("bt4g") == 1 && MagnetNative.sourceRank("eztv") == 2, "source rank")
var v = merged[0]; v.verdict = MagnetVerdict(state: .verified, verifiedSeeds: 7, verifiedPeers: 1)
check(MagnetNative.sortSeeds(v) == 7, "verified seeds win")
check(MagnetNative.sortSeeds(merged.first { $0.source == "uindex" }!) == 1234, "else best claim")

// challenge detection
check(LooksChallengedProbe.looksChallenged("Just a moment...") && LooksChallengedProbe.looksChallenged("cf-chl-widget") && LooksChallengedProbe.looksChallenged("Verify you are human"), "challenge phrases")
check(!LooksChallengedProbe.looksChallenged("uindex.org trending"), "normal page not challenged")

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
}
runAll()
