// Witness for implement-unreadable-directory-is-not-an-empty-folder. Pure Foundation, no AppKit.
import Foundation

var bad = 0
func expect(_ name: String, _ ok: Bool) {
    if !ok { bad += 1; print("WITNESS FAIL \(name)") } else { print("WITNESS PASS \(name)") }
}
let fm = FileManager.default
let root = NSTemporaryDirectory() + "autoload-witness-\(getpid())"
let full = root + "/with-sidecar"
let empty = root + "/empty"
try? fm.createDirectory(atPath: full, withIntermediateDirectories: true)
try? fm.createDirectory(atPath: empty, withIntermediateDirectories: true)
fm.createFile(atPath: full + "/movie.mp4", contents: Data())
fm.createFile(atPath: full + "/movie.srt", contents: Data())

// 1. a folder with one sidecar: found, and the shipped read returns it
if case .found(let c) = SubtitleAutoLoad.discoverOutcome(forVideoPath: full + "/movie.mp4") {
    expect("found-one", c.count == 1 && c[0].path == full + "/movie.srt" && c[0].tag == nil)
} else { expect("found-one", false) }
expect("found-one-shipped-read", SubtitleAutoLoad.discover(forVideoPath: full + "/movie.mp4").count == 1)

// 2. an empty folder: found, with nothing in it - a fact, not a refusal
expect("empty-is-found-empty", SubtitleAutoLoad.discoverOutcome(forVideoPath: empty + "/movie.mp4") == .found([]))
expect("empty-shipped-read", SubtitleAutoLoad.discover(forVideoPath: empty + "/movie.mp4").isEmpty)

// 3. a folder that cannot be read: refused, naming the folder; the shipped read still answers []
let missing = root + "/does-not-exist/movie.mp4"
if case .refused(.unreadableDirectory(let path, let reason)) = SubtitleAutoLoad.discoverOutcome(forVideoPath: missing) {
    expect("refusal-names-the-folder", path == root + "/does-not-exist" && !reason.isEmpty)
} else { expect("refusal-names-the-folder", false) }
expect("refusal-shipped-read", SubtitleAutoLoad.discover(forVideoPath: missing).isEmpty)

// 4. a path with no usable basename: its own refusal, not the folder's
expect("no-basename", SubtitleAutoLoad.discoverOutcome(forVideoPath: full + "/") == .refused(.noUsableBasename))

try? fm.removeItem(atPath: root)
if bad != 0 { print("WITNESS FAILURES \(bad)"); exit(1) }
print("WITNESS CLEAN 6")
