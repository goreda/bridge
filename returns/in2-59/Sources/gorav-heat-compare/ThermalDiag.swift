import Foundation

/// Pure comparison of two direct-log texts (gorav run vs mpv run). Foundation only.
/// Row shape read from the bridge snapshot 2ddfc14e (build.sh emit(), provenance_test.py REAL_PFX,
/// capture.py PATTERN): "[ts=<ISO8601 ms Z> cpu_system_pct=<%.1f|unavailable> cpu_temp_c=<%.1f|unavailable>
/// cpu_temp_max_c=... sample_age_s=... temp_source=...] <body>", body for the playback row:
/// "playback-cost gor=<n> mpv=<n> ffmpeg=<n> ffmpegWorkers=<n> [vr=<0|1>] sampleEvery_s=10 metric=ps_cpu_percent [thermal=<n> ...]"
/// (the writer in Sources/gor/Session/Diag.swift:83 emits vr=; capture.py PATTERN has no vr=, so both shapes are accepted).
/// Output never contains text from a log line: only labels, counts and numbers.
public enum ThermalDiag {

    /// Minimum samples per verdict metric, per run, after the first second is dropped.
    public static let minSamples = 5
    /// Seconds from the run's first timestamp that are excluded.
    public static let excludedLeadSeconds = 1.0

    public enum ExitCode {
        public static let ok: Int32 = 0            // gorav is not above mpv on cpu_system_pct or cpu_temp_c
        public static let hotter: Int32 = 1        // gorav median temperature or CPU above mpv
        public static let insufficient: Int32 = 2  // fewer than minSamples in a verdict metric
        public static let usage: Int32 = 3         // bad arguments or an unreadable log file
    }

    public struct Run: Equatable, Sendable {
        public var cpuSystemPct: [Double] = []
        public var cpuTempC: [Double] = []
        public var psPercent: [Double] = []
        public var rowsWithoutTimestamp = 0
        public var excludedLead = 0
    }

    public struct Report: Equatable, Sendable {
        public let text: String
        public let exitCode: Int32
    }

    private static let playbackCost = try! NSRegularExpression(
        pattern: #"playback-cost gor=([0-9.]+) mpv=([0-9.]+) ffmpeg=([0-9.]+) ffmpegWorkers=([0-9]+)(?: vr=[01])? sampleEvery_s=10 metric=ps_cpu_percent"#)

    /// Seconds since 1970 for "YYYY-MM-DDTHH:MM:SS(.fff)Z", nil for any other shape.
    static func epoch(_ s: String) -> Double? {
        let u = Array(s.utf8)
        guard u.count >= 20, u.last == UInt8(ascii: "Z") else { return nil }
        func num(_ a: Int, _ b: Int) -> Int? {
            guard b <= u.count else { return nil }
            var v = 0
            for i in a..<b { guard u[i] >= 48 && u[i] <= 57 else { return nil }; v = v * 10 + Int(u[i] - 48) }
            return v
        }
        guard let y = num(0, 4), u[4] == 45, let mo = num(5, 7), u[7] == 45, let d = num(8, 10), u[10] == 84,
              let h = num(11, 13), u[13] == 58, let mi = num(14, 16), u[16] == 58, let sec = num(17, 19) else { return nil }
        guard (1...12).contains(mo), (1...31).contains(d), h < 24, mi < 60, sec < 61 else { return nil }
        var frac = 0.0
        if u[19] == 46 {
            guard u.count >= 22 else { return nil }
            let digits = u[20..<(u.count - 1)]
            guard digits.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { return nil }
            frac = Double("0." + String(decoding: digits, as: UTF8.self)) ?? 0
        } else if u.count != 20 { return nil }
        // days from civil (proleptic Gregorian)
        let yy = mo <= 2 ? y - 1 : y
        let era = (yy >= 0 ? yy : yy - 399) / 400
        let yoe = yy - era * 400
        let doy = (153 * (mo + (mo > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        let days = era * 146097 + doe - 719468
        return Double(days) * 86400 + Double(h * 3600 + mi * 60 + sec) + frac
    }

    /// Value of a number field: nil for "unavailable", non-finite, negative-percent or malformed text.
    static func number(_ s: Substring) -> Double? {
        guard let v = Double(s), v.isFinite else { return nil }
        return v
    }

    struct Row { var ts: Double?; var cpu: Double?; var temp: Double?; var ps: Double? }

    static func parseRow(_ rawLine: Substring) -> Row? {
        let line = rawLine.hasSuffix("\r") ? rawLine.dropLast() : rawLine
        var ts: Double? = nil, cpu: Double? = nil, temp: Double? = nil
        var body = line
        var sawPrefix = false
        if line.hasPrefix("["), let close = line.range(of: "] ") {
            let inner = line[line.index(after: line.startIndex)..<close.lowerBound]
            let pairs = inner.split(separator: " ", omittingEmptySubsequences: true)
            // Only the exact known prefix shape (key=value fields) counts as a prefix.
            if !pairs.isEmpty, pairs.allSatisfy({ p in
                guard let eq = p.firstIndex(of: "="), eq != p.startIndex else { return false }
                return p[..<eq].allSatisfy { $0.isLetter || $0 == "_" } && !p.contains("]")
            }) {
                sawPrefix = true
                for p in pairs {
                    let eq = p.firstIndex(of: "=")!
                    let k = p[..<eq], v = p[p.index(after: eq)...]
                    switch k {
                    case "ts": ts = epoch(String(v))
                    case "cpu_system_pct": cpu = number(v).flatMap { $0 >= 0 && $0 <= 100_000 ? $0 : nil }
                    case "cpu_temp_c": temp = number(v).flatMap { $0 > -50 && $0 < 200 ? $0 : nil }
                    default: break
                    }
                }
                body = line[close.upperBound...]
            }
        }
        var ps: Double? = nil
        let text = String(body)
        if let m = playbackCost.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let r = Range(m.range(at: 1), in: text) {
            ps = number(text[r]).flatMap { $0 >= 0 ? $0 : nil }
        }
        if !sawPrefix && ps == nil { return nil }
        return Row(ts: ts, cpu: cpu, temp: temp, ps: ps)
    }

    public static func collect(_ text: String) -> Run {
        var rows: [Row] = []
        // "\r\n" is one Character in Swift, so split on Foundation newlines, not on "\n".
        for line in text.components(separatedBy: .newlines) where !line.isEmpty {
            if let r = parseRow(Substring(line)) { rows.append(r) }
        }
        var run = Run()
        guard let start = rows.compactMap({ $0.ts }).min() else {
            run.rowsWithoutTimestamp = rows.count
            return run
        }
        for r in rows {
            guard let t = r.ts else { run.rowsWithoutTimestamp += 1; continue }
            if t < start + excludedLeadSeconds { run.excludedLead += 1; continue }
            if let v = r.cpu { run.cpuSystemPct.append(v) }
            if let v = r.temp { run.cpuTempC.append(v) }
            if let v = r.ps { run.psPercent.append(v) }
        }
        return run
    }

    public static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let s = values.sorted()
        let n = s.count
        return n % 2 == 1 ? s[n / 2] : (s[n / 2 - 1] + s[n / 2]) / 2
    }

    static func f(_ v: Double) -> String { String(format: "%.2f", v) }
    static func signed(_ v: Double) -> String { String(format: "%+.2f", v) }

    public static func compare(goravLog: String, mpvLog: String) -> Report {
        let g = collect(goravLog), m = collect(mpvLog)
        var lines: [String] = []
        lines.append("gorav-heat-compare: first \(f(excludedLeadSeconds)) s of each run excluded, minimum \(minSamples) samples per metric")
        lines.append("samples gorav: cpu_system_pct=\(g.cpuSystemPct.count) cpu_temp_c=\(g.cpuTempC.count) ps_cpu_percent=\(g.psPercent.count) no_ts=\(g.rowsWithoutTimestamp)")
        lines.append("samples mpv:   cpu_system_pct=\(m.cpuSystemPct.count) cpu_temp_c=\(m.cpuTempC.count) ps_cpu_percent=\(m.psPercent.count) no_ts=\(m.rowsWithoutTimestamp)")

        let short = [("cpu_system_pct", g.cpuSystemPct.count, m.cpuSystemPct.count),
                     ("cpu_temp_c", g.cpuTempC.count, m.cpuTempC.count)]
            .filter { $0.1 < minSamples || $0.2 < minSamples }
        func row(_ name: String, _ a: [Double], _ b: [Double]) {
            if let x = median(a), let y = median(b) {
                lines.append("\(name) median gorav=\(f(x)) mpv=\(f(y)) diff=\(signed(x - y))")
            } else {
                lines.append("\(name) median n/a")
            }
        }
        row("cpu_system_pct", g.cpuSystemPct, m.cpuSystemPct)
        row("cpu_temp_c", g.cpuTempC, m.cpuTempC)
        row("ps_cpu_percent(gor=)", g.psPercent, m.psPercent)
        lines.append("GPU n/a")

        if !short.isEmpty {
            lines.append("INSUFFICIENT: " + short.map { "\($0.0) gorav=\($0.1) mpv=\($0.2)" }.joined(separator: ", "))
            return Report(text: lines.joined(separator: "\n") + "\n", exitCode: ExitCode.insufficient)
        }
        let cpuHotter = median(g.cpuSystemPct)! > median(m.cpuSystemPct)!
        let tempHotter = median(g.cpuTempC)! > median(m.cpuTempC)!
        if cpuHotter || tempHotter {
            let which = [cpuHotter ? "cpu_system_pct" : nil, tempHotter ? "cpu_temp_c" : nil].compactMap { $0 }
            lines.append("VERDICT HOTTER: gorav above mpv on " + which.joined(separator: ", "))
            return Report(text: lines.joined(separator: "\n") + "\n", exitCode: ExitCode.hotter)
        }
        lines.append("VERDICT OK: gorav not above mpv on cpu_system_pct and cpu_temp_c")
        return Report(text: lines.joined(separator: "\n") + "\n", exitCode: ExitCode.ok)
    }
}
