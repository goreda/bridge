#!/usr/bin/env bash
# Lab-only red/green test for SubtitleTrack. No product source bundled.
# Usage: bash this-script VERIFIED_BASE.swift FIX.patch
# Set SWIFT_FRONTEND to a swift-frontend executable if not on PATH.
set -euo pipefail
if [[ $# != 2 ]]; then
    printf 'usage: %s VERIFIED_BASE.swift FIX.patch\n' "$0" >&2
    exit 2
fi
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/Sources/GorAVSubtitles"
base="$work/Sources/GorAVSubtitles/SubtitleTrack.swift"
cp -- "$1" "$base"
cp -- "$2" "$work/fix.patch"
cp -- "$base" "$work/Base.swift"
(cd "$work" && git apply --check fix.patch && git apply fix.patch)
cat > "$work/Support.swift" <<'STUB4W8C'
import Foundation

// Lab-only shim for the two unqualified FileManager calls in the loader.
// Normal reads use Foundation. Overrides model missing metadata on a benign fixture.
final class FileManager {
    nonisolated(unsafe) static let `default` = FileManager()
    enum Metadata { case real, missingSize, wrongType, unavailable }
    var metadata = Metadata.real
    var statCount = 0
    var readCount = 0
    func reset(_ metadata: Metadata = .real) {
        self.metadata = metadata
        statCount = 0
        readCount = 0
    }
    func attributesOfItem(atPath path: String) throws -> [FileAttributeKey: Any] {
        statCount += 1
        switch metadata {
        case .real: return try Foundation.FileManager.default.attributesOfItem(atPath: path)
        case .missingSize: return [:]
        case .wrongType: return [.size: "unavailable"]
        case .unavailable: throw CocoaError(.fileReadUnknown)
        }
    }
    func contents(atPath path: String) -> Data? {
        readCount += 1
        return Foundation.FileManager.default.contents(atPath: path)
    }
}

// Parser doubles keep focus on what SubtitleTrack passes through and maps.
public struct SubtitleCue: Equatable, Sendable { let text: String }
public enum SRTParser {
    public enum ParseError: Error { case rejected }
    public static func parse(_ text: String) throws -> [SubtitleCue] {
        if text == "reject" { throw ParseError.rejected }
        return [SubtitleCue(text: text)]
    }
}
public enum VTTParser {
    struct Limits {
        static let `default` = Limits(maxBytes: 16 * 1024 * 1024, maxLineScalars: 65_536)
        let maxBytes: Int
        let maxLineScalars: Int
    }
    enum VTTError: Error { case inputTooLarge(Int), lineTooLong(Int, Int), rejected }
    static func parseThrowing(_ text: String) throws -> [SubtitleCue] {
        switch text {
        case "byte refusal": throw VTTError.inputTooLarge(5)
        case "line refusal": throw VTTError.lineTooLong(1, 5)
        default: return [SubtitleCue(text: text)]
        }
    }
}
public enum ASSParser {
    public struct Style: Equatable, Sendable { let name: String }
    public struct OverrideReport: Equatable, Sendable { let name: String }
    public struct SkippedStyle: Equatable, Sendable { let name: String }
    enum ParseError: Error { case rejected }
    struct Document {
        let cues: [SubtitleCue]
        let styles: [Style]
        let unsupportedOverrides: [OverrideReport]
        let skippedStyles: [SkippedStyle]
        let playResX: Int?
        let playResY: Int?
    }
    static func parse(_ text: String) throws -> Document {
        if text == "reject" { throw ParseError.rejected }
        return Document(cues: [.init(text: text)], styles: [.init(name: "style")],
                        unsupportedOverrides: [.init(name: "override")], skippedStyles: [.init(name: "skip")],
                        playResX: 640, playResY: 480)
    }
}
STUB4W8C
cat > "$work/Checks.swift" <<'CHECKS7KJ4'
import Foundation

let fm = FileManager.default
let real = Foundation.FileManager.default
let dir = real.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
try real.createDirectory(at: dir, withIntermediateDirectories: false)
defer { try? real.removeItem(at: dir) }
func fixture(_ file: String, _ content: Data) throws -> String {
    let url = dir.appendingPathComponent(file)
    try content.write(to: url)
    return url.path
}
func check<T>(_ label: String, metadata: FileManager.Metadata = .real,
              _ test: () throws -> T, matches: (Result<T, Error>) -> Bool) {
    fm.reset(metadata)
    let result = Result(catching: test)
    let passed = matches(result)
    print("\(passed ? "PASS" : "FAIL") \(label) (attributes=\(fm.statCount), reads=\(fm.readCount))")
    if passed { totals.passed += 1 } else { totals.failed += 1 }
}
func refuse(_ label: String, path: String, metadata: FileManager.Metadata = .real,
            _ expected: SubtitleTrack.LoadError, counts: @autoclosure () -> Bool = true) {
    check(label, metadata: metadata) { try SubtitleTrack.load(path: path) } matches: { result in
        if case .failure(let error) = result { return (error as? SubtitleTrack.LoadError) == expected && counts() }
        return false
    }
}
struct Totals { var passed = 0; var failed = 0 }
var totals = Totals()
let subtitle = "1\n00:00:00,000 --> 00:00:01,000\nHello\n"
let srt = try fixture("normal.srt", Data(subtitle.utf8))
for metadata in [FileManager.Metadata.missingSize, .wrongType, .unavailable] {
    refuse("size metadata \(metadata)", path: srt, metadata: metadata, .unreadable(path: srt),
           counts: fm.statCount == 1 && fm.readCount == 0)
}
for ext in ["srt", "vtt", "ass", "ssa"] {
    let path = try fixture("ordinary.\(ext)", Data(subtitle.utf8))
    let isASS = ext == "ass" || ext == "ssa"
    let expected = SubtitleTrack.Track(format: isASS ? "ass" : ext, cues: [.init(text: subtitle)],
                                       styles: isASS ? [.init(name: "style")] : [],
                                       unsupportedOverrides: isASS ? [.init(name: "override")] : [],
                                       skippedStyles: isASS ? [.init(name: "skip")] : [],
                                       playResX: isASS ? 640 : nil, playResY: isASS ? 480 : nil)
    check("ordinary \(ext) same track") { try SubtitleTrack.load(path: path) } matches: { result in
        (try? result.get()) == expected && fm.readCount == 1
    }
}
let big = try fixture("large.srt", Data())
let maxBytes = VTTParser.Limits.default.maxBytes
do {
    let handle = try FileHandle(forWritingTo: URL(fileURLWithPath: big))
    defer { try? handle.close() }
    try handle.truncate(atOffset: UInt64(maxBytes + 1))
}
refuse("one byte over byte limit", path: big, .oversized(path: big, bytes: maxBytes + 1, limit: maxBytes), counts: fm.readCount == 0)
let missing = dir.appendingPathComponent("missing.srt").path
refuse("missing file", path: missing, .unreadable(path: missing))
let unknown = dir.appendingPathComponent("missing.txt").path
refuse("unknown extension before metadata", path: unknown, .unknownFormat(path: unknown), counts: fm.statCount == 0 && fm.readCount == 0)
let invalid = try fixture("bad-utf8.srt", Data([0xff]))
refuse("invalid UTF-8", path: invalid, .unreadable(path: invalid))
let maxLine = VTTParser.Limits.default.maxLineScalars
let longLine = try fixture("single-line.ass", Data(repeating: 0x61, count: maxLine + 1))
refuse("overlong line", path: longLine, .overlongLine(path: longLine, characters: maxLine + 1, limit: maxLine))
for ext in ["srt", "ass"] {
    let path = try fixture("malformed.\(ext)", Data("reject".utf8))
    refuse("parser error translated for \(ext)", path: path, .malformed(path: path, detail: "rejected"))
}
let vttBytes = "byte refusal"
let byteRefusal = try fixture("parser-byte-refusal.vtt", Data(vttBytes.utf8))
refuse("VTT parser byte refusal mapped", path: byteRefusal, .oversized(path: byteRefusal, bytes: vttBytes.utf8.count, limit: 5))
let lineRefusal = try fixture("parser-line-refusal.vtt", Data("line refusal".utf8))
refuse("VTT parser line refusal mapped", path: lineRefusal, .overlongLine(path: lineRefusal, characters: maxLine, limit: 5))
print("\(totals.passed) passed / \(totals.failed) failed")
if totals.failed > 0 { exit(1) }
CHECKS7KJ4
runner=${SWIFT_FRONTEND:-swift-frontend}
"$runner" -version
cat "$work/Support.swift" "$work/Base.swift" "$work/Checks.swift" > "$work/Run-base.swift"
cat "$work/Support.swift" "$base" "$work/Checks.swift" > "$work/Run-patch.swift"
base_status=0
"$runner" -interpret "$work/Run-base.swift" > "$work/base.log" 2>&1 || base_status=$?
patch_status=0
"$runner" -interpret "$work/Run-patch.swift" > "$work/patch.log" 2>&1 || patch_status=$?
printf '\nBase (exit %s)\n' "$base_status"
cat "$work/base.log"
printf '\nPatch (exit %s)\n' "$patch_status"
cat "$work/patch.log"
[[ $base_status == 1 && $patch_status == 0 ]]
grep -qx '13 passed / 3 failed' "$work/base.log"
grep -qx '16 passed / 0 failed' "$work/patch.log"
