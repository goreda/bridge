// Subtitles/WhisperModelDownload.swift
// Whisper model manifest rows and the one install path: what this machine may download, one transfer to
// <file>.part, size and sha256 checked against the row, one rename. No model bytes are vendored, so the
// manifest row is the only statement of what a file must be.
// Uses: Foundation, Metal
// Engine: none
import Foundation
import Metal

/// One row of Resources/whisper/models.tsv: model, backend, file, bytes, sha256, url, tab separated.
/// '#' lines and blank lines are comments; see the header of that file for the command that produces rows.
struct WhisperManifestRow: Equatable {
    let model: String
    let backend: String
    let file: String
    let bytes: Int
    let sha256: String
    let url: String

    /// The name the model carries once it is on disk: ggml-<name>.bin is what discoveredModels() reports,
    /// and a manifest row's model name need not be the same string (large-v3-turbo vs large-v3-turbo-q5_0).
    var discoveredName: String {
        String(file.dropFirst("ggml-".count).dropLast(".bin".count))
    }

    /// Usable only when every field can be checked against the bytes: an exact size, 64 lower-case hex,
    /// https, and a file name that cannot leave models/ (no separator, no dot-dot).
    var isVerifiable: Bool {
        guard bytes > 0, sha256.count == 64,
              sha256.allSatisfy({ $0.isHexDigit && !$0.isUppercase }),
              url.hasPrefix("https://"),
              file.hasPrefix("ggml-"), file.hasSuffix(".bin"),
              !file.contains("/"), !file.contains("..") else { return false }
        return true
    }
}

enum WhisperManifest {
    /// Rows in file order. A line with the wrong column count or a size that is not an integer is dropped,
    /// not repaired: a line that cannot be read is not a row, and a half-read row would verify nothing.
    static func parse(_ text: String) -> [WhisperManifestRow] {
        var rows: [WhisperManifestRow] = []
        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, !line.hasPrefix("#") else { continue }
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 6, let bytes = Int(fields[3]) else { continue }
            rows.append(WhisperManifestRow(model: fields[0], backend: fields[1], file: fields[2],
                                           bytes: bytes, sha256: fields[4], url: fields[5]))
        }
        return rows
    }

    /// The rows this machine may download: "any" and "cpu" everywhere, "metal" only with a Metal device.
    /// An unverifiable row is never offered: there would be nothing to check the download against.
    static func offered(_ rows: [WhisperManifestRow], metalAvailable: Bool) -> [WhisperManifestRow] {
        rows.filter { row in
            guard row.isVerifiable else { return false }
            switch row.backend {
            case "any", "cpu": return true
            case "metal": return metalAvailable
            default: return false
            }
        }
    }
}

/// Why an install did not end with verified bytes at the real name.
enum WhisperInstallReject: Equatable {
    case rowNotVerifiable
    case download(String)
    case size(expected: Int, got: Int)
    case hash(expected: String, got: String)
    case rename(String)
}

enum WhisperInstallResult: Equatable {
    case installed(path: String)
    case reused(path: String)
    case rejected(WhisperInstallReject)
}

/// The one install path. Every decision is synchronous and the transfer is injected, so a test drives it
/// with fake bytes and no network; the production fetch is the only part that touches URLSession.
final class WhisperModelInstaller {

    /// fetch(url, destination) must leave the complete response body at destination, or throw.
    typealias Fetch = (_ url: URL, _ destination: URL) throws -> Void

    /// Decides whether a "metal" row is offered at all.
    static var metalAvailable: Bool { MTLCreateSystemDefaultDevice() != nil }

    let modelsDir: URL
    private let fetch: Fetch
    private let report: (String) -> Void

    init(modelsDir: URL,
         fetch: @escaping Fetch = WhisperModelInstaller.urlSessionFetch,
         report: @escaping (String) -> Void = { print($0) }) {
        self.modelsDir = modelsDir
        self.fetch = fetch
        self.report = report
    }

    func destination(for row: WhisperManifestRow) -> URL {
        modelsDir.appendingPathComponent(row.file)
    }

    /// The path of a file that IS the row's bytes, or nil. This is the only meaning of installed the
    /// download path uses: the right name with the wrong bytes is not an installed model.
    func verifiedPath(for row: WhisperManifestRow) -> String? {
        let url = destination(for: row)
        guard fileMatches(row, at: url) else { return nil }
        return url.path
    }

    /// Installed as far as a menu needs to know without hashing gigabytes: the name is there and the size is
    /// the row's. Selection re-checks the hash before anything runs.
    func installedBySize(_ row: WhisperManifestRow) -> Bool {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: destination(for: row).path),
              let size = attrs[.size] as? NSNumber else { return false }
        return size.intValue == row.bytes
    }

    func install(_ row: WhisperManifestRow) -> WhisperInstallResult {
        if let path = verifiedPath(for: row) {
            report("whisper-model: reuse model=\(row.model) file=\(row.file) sha256=\(row.sha256)")
            return .reused(path: path)
        }
        guard row.isVerifiable, let url = URL(string: row.url) else {
            return .rejected(.rowNotVerifiable)
        }
        let dest = destination(for: row)
        let part = modelsDir.appendingPathComponent(row.file + ".part")
        // A .part from an earlier run carries no record of what it is, so it is never trusted or resumed.
        try? FileManager.default.removeItem(at: part)
        try? FileManager.default.createDirectory(at: modelsDir, withIntermediateDirectories: true)
        report("whisper-model: start model=\(row.model) file=\(row.file) bytes=\(row.bytes) url=\(row.url)")
        let started = Date()
        do {
            try fetch(url, part)
        } catch {
            try? FileManager.default.removeItem(at: part)
            report("whisper-model: reject model=\(row.model) file=\(row.file) reason=download error=\(error.localizedDescription) kept=-")
            return .rejected(.download(error.localizedDescription))
        }
        guard let measured = Self.hashFile(part) else {
            try? FileManager.default.removeItem(at: part)
            report("whisper-model: reject model=\(row.model) file=\(row.file) reason=unreadable expected=\(row.sha256) got=- kept=-")
            return .rejected(.download("unreadable download"))
        }
        guard measured.bytes == row.bytes else {
            let kept = keepBadPart(part, row: row, got: measured.sha256)
            report("whisper-model: reject model=\(row.model) file=\(row.file) reason=size expected=\(row.bytes) got=\(measured.bytes) kept=\(kept)")
            return .rejected(.size(expected: row.bytes, got: measured.bytes))
        }
        guard measured.sha256 == row.sha256 else {
            let kept = keepBadPart(part, row: row, got: measured.sha256)
            report("whisper-model: reject model=\(row.model) file=\(row.file) reason=sha256 expected=\(row.sha256) got=\(measured.sha256) kept=\(kept)")
            return .rejected(.hash(expected: row.sha256, got: measured.sha256))
        }
        // Verified bytes only from here: the real name is reached by one rename, never by a partial write.
        if FileManager.default.fileExists(atPath: dest.path) {
            try? FileManager.default.removeItem(at: dest)
        }
        do {
            try FileManager.default.moveItem(at: part, to: dest)
        } catch {
            report("whisper-model: reject model=\(row.model) file=\(row.file) reason=rename error=\(error.localizedDescription) kept=\(part.path)")
            return .rejected(.rename(error.localizedDescription))
        }
        let ms = Int(Date().timeIntervalSince(started) * 1000)
        report("whisper-model: done model=\(row.model) file=\(row.file) bytes=\(row.bytes) sha256=\(measured.sha256) path=\(dest.path) ms=\(ms)")
        return .installed(path: dest.path)
    }

    /// A file that failed verification keeps its bytes for inspection under a name nothing reads.
    private func keepBadPart(_ part: URL, row: WhisperManifestRow, got: String) -> String {
        let bad = modelsDir.appendingPathComponent(row.file + ".part.bad-" + String(got.prefix(12)))
        try? FileManager.default.removeItem(at: bad)
        do {
            try FileManager.default.moveItem(at: part, to: bad)
            return bad.path
        } catch {
            return part.path
        }
    }

    private func fileMatches(_ row: WhisperManifestRow, at url: URL) -> Bool {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? NSNumber, size.intValue == row.bytes,
              let measured = Self.hashFile(url) else { return false }
        return measured.sha256 == row.sha256
    }

    /// Size and sha256 in one streaming pass, 1 MiB at a time: a model is hundreds of megabytes and is never
    /// read into memory. A read error ends the pass short, and the size check then rejects the file.
    static func hashFile(_ url: URL) -> (bytes: Int, sha256: String)? {
        guard let handle = FileHandle(forReadingAtPath: url.path) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256Pure.Hasher()
        var total = 0
        while true {
            // `try?` already flattens read(upToCount:)'s Data? into Data, so the second binding was a conditional
            // binding on a non-Optional and the file did not compile (2026-12-17, first error of receipt 50083684259).
            guard let chunk = try? handle.read(upToCount: 1 << 20), !chunk.isEmpty else { break }
            total += chunk.count
            hasher.update([UInt8](chunk))
        }
        return (total, hasher.hex())
    }

    /// The production fetch: URLSession writes a system temp file, which is moved onto the destination. Never
    /// a memory buffer, because the file is hundreds of megabytes. Blocking here is safe: install() runs on a
    /// utility queue, never on main.
    static func urlSessionFetch(_ url: URL, _ destination: URL) throws {
        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        let semaphore = DispatchSemaphore(value: 0)
        let outcome = FetchOutcome()
        URLSession.shared.downloadTask(with: request) { temp, response, error in
            defer { semaphore.signal() }
            if let error = error {
                outcome.error = error
                return
            }
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                outcome.error = NSError(domain: "WhisperModelDownload", code: http.statusCode,
                                        userInfo: [NSLocalizedDescriptionKey: "HTTP \(http.statusCode)"])
                return
            }
            guard let temp = temp else {
                outcome.error = NSError(domain: "WhisperModelDownload", code: -1,
                                        userInfo: [NSLocalizedDescriptionKey: "no response body"])
                return
            }
            do {
                try? FileManager.default.removeItem(at: destination)
                try FileManager.default.moveItem(at: temp, to: destination)
            } catch {
                outcome.error = error
            }
        }.resume()
        semaphore.wait()
        if let error = outcome.error { throw error }
    }

    /// Carries the task's result across the completion handler; the semaphore orders the two sides.
    private final class FetchOutcome: @unchecked Sendable {
        var error: Error?
    }
}
