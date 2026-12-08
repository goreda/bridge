// Test host for ThermalDiag and the gorav-heat-compare binary.
// usage: gorav-heat-compare-tests <path-to-built-gorav-heat-compare>
// All log lines are INVENTED fixtures built from the shapes read in the bridge snapshot 2ddfc14e
// (build.sh emit prefix, capture.py playback-cost pattern). goreda adds the two real lines.
import Foundation

final class Counter: @unchecked Sendable { var pass = 0; var fail = 0 }
let counter = Counter()
func check(_ name: String, _ ok: Bool) {
    if ok { counter.pass += 1; print("PASS \(name)") } else { counter.fail += 1; print("FAIL \(name)") }
}

func ts(_ sec: Int, _ ms: Int = 0) -> String {
    // 2026-11-18T21:23:00Z + sec
    let s = 23 * 60 + sec
    return String(format: "2026-11-18T21:%02d:%02d.%03dZ", s / 60, s % 60, ms)
}
func fmt(_ v: Double?) -> String { v.map { String(format: "%.1f", $0) } ?? "unavailable" }
/// fixture row with the writer's prefix
func row(_ sec: Int, cpu: Double?, temp: Double?, ms: Int = 0, body: String = "[mpv] fixture row") -> String {
    "[ts=\(ts(sec, ms)) cpu_system_pct=\(fmt(cpu)) cpu_temp_c=\(fmt(temp)) cpu_temp_max_c=\(fmt(temp)) sample_age_s=0.4 temp_source=hid_cpu_average] \(body)"
}
func ps(_ gor: Double) -> String {
    "playback-cost gor=\(fmt(gor)) mpv=96.1 ffmpeg=210.2 ffmpegWorkers=2 sampleEvery_s=10 metric=ps_cpu_percent"
}
/// n samples, one per second starting at second 2 (after the excluded lead), preceded by a row at second 0
func log(cpu: [Double], temp: [Double], psv: [Double] = []) -> String {
    var lines = [row(0, cpu: 1, temp: 30)]
    for i in 0..<max(cpu.count, temp.count) {
        lines.append(row(2 + i, cpu: i < cpu.count ? cpu[i] : nil, temp: i < temp.count ? temp[i] : nil,
                         body: i < psv.count ? ps(psv[i]) : "[mpv] fixture row"))
    }
    return lines.joined(separator: "\n") + "\n"
}
func run(_ g: String, _ m: String) -> ThermalDiag.Report { ThermalDiag.compare(goravLog: g, mpvLog: m) }
let five = [10.0, 10, 10, 10, 10]
let tFive = [60.0, 60, 60, 60, 60]

// ---- verdicts ----
do {
    let r = run(log(cpu: five, temp: [70, 70, 70, 70, 70]), log(cpu: five, temp: tFive))
    check("hotter (temp): exit 1", r.exitCode == ThermalDiag.ExitCode.hotter)
    check("hotter (temp): names cpu_temp_c only", r.text.contains("VERDICT HOTTER: gorav above mpv on cpu_temp_c\n"))
    check("hotter (temp): diff printed +10.00", r.text.contains("cpu_temp_c median gorav=70.00 mpv=60.00 diff=+10.00"))
}
do {
    let r = run(log(cpu: [20, 20, 20, 20, 20], temp: tFive), log(cpu: five, temp: tFive))
    check("hotter (cpu only): exit 1", r.exitCode == 1)
    check("hotter (cpu only): names cpu_system_pct only", r.text.contains("on cpu_system_pct\n"))
}
do {
    let r = run(log(cpu: [20, 20, 20, 20, 20], temp: [70, 70, 70, 70, 70]), log(cpu: five, temp: tFive))
    check("hotter (both): lists both", r.exitCode == 1 && r.text.contains("on cpu_system_pct, cpu_temp_c\n"))
}
do {
    let r = run(log(cpu: five, temp: tFive), log(cpu: five, temp: tFive))
    check("equal: exit 0", r.exitCode == ThermalDiag.ExitCode.ok)
    check("equal: VERDICT OK, diffs +0.00", r.text.contains("VERDICT OK") && r.text.contains("diff=+0.00"))
}
do {
    let r = run(log(cpu: [5, 5, 5, 5, 5], temp: [50, 50, 50, 50, 50]), log(cpu: five, temp: tFive))
    check("cooler: exit 0", r.exitCode == 0 && r.text.contains("VERDICT OK"))
    check("cooler: negative diff printed", r.text.contains("diff=-5.00") && r.text.contains("diff=-10.00"))
}
do {
    let r = run(log(cpu: five, temp: [60.1, 60.1, 60.1, 60.1, 60.1]), log(cpu: five, temp: tFive))
    check("barely hotter (0.1 C) is HOTTER (strict >, no tolerance)", r.exitCode == 1)
}
do {
    let r = run(log(cpu: [20, 20, 20, 20, 20], temp: [50, 50, 50, 50, 50]), log(cpu: five, temp: tFive))
    check("cooler temp but hotter cpu is still HOTTER", r.exitCode == 1)
}

// ---- INSUFFICIENT ----
do {
    let r = run(log(cpu: [10, 10, 10, 10], temp: tFive), log(cpu: five, temp: tFive))
    check("4 cpu samples (gorav): INSUFFICIENT exit 2", r.exitCode == ThermalDiag.ExitCode.insufficient)
    check("INSUFFICIENT line names metric and counts only", r.text.contains("INSUFFICIENT: cpu_system_pct gorav=4 mpv=5\n"))
    check("INSUFFICIENT carries no VERDICT line", !r.text.contains("VERDICT"))
}
check("4 temp samples (mpv): INSUFFICIENT", run(log(cpu: five, temp: tFive), log(cpu: five, temp: [60, 60, 60, 60])).exitCode == 2)
check("exactly 5 samples: enough", run(log(cpu: five, temp: tFive), log(cpu: five, temp: tFive)).exitCode == 0)
check("empty logs: INSUFFICIENT", run("", "").exitCode == 2)
check("hotter data but too few samples stays INSUFFICIENT, not HOTTER", run(log(cpu: [99, 99], temp: [99, 99]), log(cpu: five, temp: tFive)).exitCode == 2)
do {
    // temperature unavailable on every row (the real prefix can say unavailable)
    let g = (0..<8).map { row(2 + $0, cpu: 10, temp: nil) }.joined(separator: "\n")
    let r = run(row(0, cpu: 1, temp: nil) + "\n" + g, log(cpu: five, temp: tFive))
    check("all cpu_temp_c unavailable: INSUFFICIENT on cpu_temp_c", r.exitCode == 2 && r.text.contains("cpu_temp_c gorav=0 mpv=5"))
}

// ---- first second excluded ----
do {
    // a hot spike at +0.5 s must not count; without exclusion the median would not change, so use the verdict with 5 samples:
    var g = [row(0, cpu: 10, temp: 60), row(0, cpu: 99, temp: 99, ms: 500), row(0, cpu: 99, temp: 99, ms: 999)]
    for i in 1...5 { g.append(row(i + 1, cpu: 10, temp: 60)) }
    let r = run(g.joined(separator: "\n"), log(cpu: five, temp: tFive))
    check("first 1 s excluded: spike at +0.5 s and +0.999 s ignored (equal, exit 0)", r.exitCode == 0)
    check("first 1 s excluded: sample count is 5", r.text.contains("samples gorav: cpu_system_pct=5 cpu_temp_c=5"))
}
do {
    var g: [String] = [row(0, cpu: 10, temp: 60)]
    g.append(row(1, cpu: 10, temp: 60, ms: 0))   // exactly +1.000 s is kept
    for i in 2...5 { g.append(row(i, cpu: 10, temp: 60)) }
    check("sample exactly at +1.000 s is kept", run(g.joined(separator: "\n"), log(cpu: five, temp: tFive)).text.contains("cpu_system_pct=5"))
}
do {
    // exclusion is relative to the first timestamp, not to the file's wall clock
    var g: [String] = []
    for i in 0..<6 { g.append(row(500 + i, cpu: 10, temp: 60)) }
    check("exclusion relative to first ts of the run (6 rows, first dropped)", run(g.joined(separator: "\n"), log(cpu: five, temp: tFive)).text.contains("samples gorav: cpu_system_pct=5"))
}

// ---- medians ----
check("median odd", ThermalDiag.median([3, 1, 2]) == 2)
check("median even is mean of the middle two", ThermalDiag.median([4, 1, 3, 2]) == 2.5)
check("median empty is nil", ThermalDiag.median([]) == nil)
do {
    let r = run(log(cpu: [1, 1, 1, 1, 1000], temp: tFive), log(cpu: five, temp: tFive))
    check("median resists one outlier: median 1.00 despite a 1000 sample", r.exitCode == 0 && r.text.contains("cpu_system_pct median gorav=1.00 mpv=10.00"))
}
do {
    let r = run(log(cpu: [10, 10, 10, 90, 90], temp: tFive), log(cpu: [12, 12, 12, 12, 12], temp: tFive))
    check("median not mean: two high samples do not flip the verdict", r.exitCode == 0)
}

// ---- ps percent (gor=) ----
do {
    let r = run(log(cpu: five, temp: tFive, psv: [4, 5, 6, 7, 8]), log(cpu: five, temp: tFive, psv: [90, 95, 96, 97, 99]))
    check("ps median printed with diff", r.text.contains("ps_cpu_percent(gor=) median gorav=6.00 mpv=96.00 diff=-90.00"))
    check("ps percent not in the verdict", r.exitCode == 0)
}
check("no playback-cost rows: ps n/a, verdict unaffected", { let r = run(log(cpu: five, temp: tFive), log(cpu: five, temp: tFive)); return r.text.contains("ps_cpu_percent(gor=) median n/a") && r.exitCode == 0 }())
check("playback-cost row with a different shape is ignored", {
    let g = log(cpu: five, temp: tFive, psv: []) + row(9, cpu: 10, temp: 60, body: "playback-cost gor=4.5 mpv=1 ffmpeg=2 sampleEvery_s=30 metric=other") + "\n"
    return run(g, g).text.contains("ps_cpu_percent=0") }())
check("writer shape with vr= and a thermal= tail (Diag.swift:83) is read", {
    let w = "playback-cost gor=44.0 mpv=99.0 ffmpeg=0.0 ffmpegWorkers=0 vr=1 sampleEvery_s=10 metric=ps_cpu_percent thermal=2 shadow_x=1"
    var g = log(cpu: five, temp: tFive)
    g += row(50, cpu: 10, temp: 60, body: w) + "\n"
    return run(g, g).text.contains("ps_cpu_percent=1") && run(g, g).text.contains("gorav=44.00 mpv=44.00") }())
check("vr= with a bad value is not read", { let w = "playback-cost gor=44.0 mpv=99.0 ffmpeg=0.0 ffmpegWorkers=0 vr=7 sampleEvery_s=10 metric=ps_cpu_percent"
    let g = log(cpu: five, temp: tFive) + row(50, cpu: 10, temp: 60, body: w) + "\n"; return run(g, g).text.contains("ps_cpu_percent=0") }())
check("GPU n/a always printed", run(log(cpu: five, temp: tFive), log(cpu: five, temp: tFive)).text.contains("\nGPU n/a\n"))

// ---- parsing edges ----
check("unavailable values are not samples", run(log(cpu: five, temp: tFive) + row(20, cpu: nil, temp: nil) + "\n", log(cpu: five, temp: tFive)).text.contains("cpu_system_pct=5 cpu_temp_c=5"))
check("rows with no prefix are not samples", run(log(cpu: five, temp: tFive) + "12:00:01.000 [mpv] cpu_system_pct=99 cpu_temp_c=99\n", log(cpu: five, temp: tFive)).text.contains("cpu_system_pct=5 cpu_temp_c=5"))
check("malformed numeric field skipped", run(log(cpu: five, temp: tFive) + "[ts=\(ts(30)) cpu_system_pct=abc cpu_temp_c=NaN] x\n", log(cpu: five, temp: tFive)).text.contains("cpu_system_pct=5 cpu_temp_c=5"))
check("prefix row without ts counted as no_ts, not a sample", {
    let g = log(cpu: five, temp: tFive) + "[cpu_system_pct=99.0 cpu_temp_c=99.0] x\n"
    let t = run(g, log(cpu: five, temp: tFive)).text
    return t.contains("samples gorav: cpu_system_pct=5 cpu_temp_c=5 ps_cpu_percent=0 no_ts=1") }())
check("CRLF log accepted", run(log(cpu: five, temp: tFive).replacingOccurrences(of: "\n", with: "\r\n"), log(cpu: five, temp: tFive)).exitCode == 0)
check("bad timestamp row never starts the run", ThermalDiag.epoch("2026-13-18T21:23:00.000Z") == nil && ThermalDiag.epoch("garbage") == nil)
check("epoch known value", ThermalDiag.epoch("1970-01-02T00:00:00Z") == 86400 && ThermalDiag.epoch("2000-03-01T00:00:00.500Z") == 951868800.5)
check("invalid UTF-8 bytes in a log do not crash", { let d = Data([0xFF, 0xFE, 0x0A]) + Data(log(cpu: five, temp: tFive).utf8); return ThermalDiag.compare(goravLog: String(decoding: d, as: UTF8.self), mpvLog: String(decoding: d, as: UTF8.self)).exitCode == 0 }())

// ---- privacy: a line carrying a path prints nothing of the path ----
do {
    let secret = "/Users/person/private-media/secret movie.mov"
    var g = log(cpu: five, temp: tFive)
    g += row(40, cpu: 10, temp: 60, body: "[mpv] opening \(secret) token=SECRETTOKEN123") + "\n"
    g += row(41, cpu: 10, temp: 60, body: ps(5) + " file=\(secret)") + "\n"
    let r = run(g, log(cpu: five, temp: tFive))
    check("path in log lines: not in output text", !r.text.contains("Users") && !r.text.contains("private-media") && !r.text.contains("SECRETTOKEN123") && !r.text.contains("secret movie"))
    check("path in log lines: the rows still count as samples", r.text.contains("cpu_system_pct=7") && r.text.contains("ps_cpu_percent=1"))
}

// ---- the binary: exit codes, stdout, stderr, no path echo ----
if CommandLine.arguments.count >= 2 {
    let tool = CommandLine.arguments[1]
    let dir = NSTemporaryDirectory() + "heat-compare-tests-\(getpid())-\(UInt32.random(in: 0...UInt32.max))/private-name-dir"
    try! FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(atPath: (dir as NSString).deletingLastPathComponent) }
    func write(_ name: String, _ text: String) -> String { let p = dir + "/" + name; try! text.write(toFile: p, atomically: true, encoding: .utf8); return p }
    func exec(_ args: [String]) -> (code: Int32, out: String, err: String) {
        let p = Process(); p.executableURL = URL(fileURLWithPath: tool); p.arguments = args
        let o = Pipe(), e = Pipe(); p.standardOutput = o; p.standardError = e
        try! p.run()
        let od = o.fileHandleForReading.readDataToEndOfFile(), ed = e.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus, String(decoding: od, as: UTF8.self), String(decoding: ed, as: UTF8.self))
    }
    let gHot = write("gorav-hot.log", log(cpu: five, temp: [70, 70, 70, 70, 70]))
    let mpv = write("mpv.log", log(cpu: five, temp: tFive))
    let gCool = write("gorav-cool.log", log(cpu: [5, 5, 5, 5, 5], temp: [50, 50, 50, 50, 50]))
    let gFew = write("gorav-few.log", log(cpu: [10, 10], temp: [60, 60]))
    let hot = exec([gHot, mpv])
    check("binary: hotter exits 1", hot.code == 1 && hot.out.contains("VERDICT HOTTER"))
    let cool = exec([gCool, mpv])
    check("binary: cooler exits 0", cool.code == 0 && cool.out.contains("VERDICT OK"))
    let few = exec([gFew, mpv])
    check("binary: INSUFFICIENT exits 2", few.code == 2 && few.out.contains("INSUFFICIENT"))
    check("binary: stdout and stderr never contain the path", ![hot, cool, few].contains { $0.out.contains("private-name-dir") || $0.err.contains("private-name-dir") || $0.out.contains(dir) })
    let missing = exec([dir + "/no-such-file.log", mpv])
    check("binary: unreadable file exits 3", missing.code == 3)
    check("binary: unreadable file message has no path", missing.err.contains("cannot read gorav log") && !missing.err.contains("private-name-dir") && !missing.err.contains("no-such-file") && missing.out.isEmpty)
    let missing2 = exec([gHot, dir + "/no-such-mpv.log"])
    check("binary: unreadable mpv file exits 3, names the label only", missing2.code == 3 && missing2.err.contains("cannot read mpv log") && !missing2.err.contains("no-such-mpv"))
    let usage = exec([gHot])
    check("binary: one argument exits 3 with usage", usage.code == 3 && usage.err.contains("usage:"))
    check("binary: no arguments exits 3", exec([]).code == 3)
    check("binary: three arguments exits 3", exec([gHot, mpv, mpv]).code == 3)
    check("binary: argument order matters (swapped hot/cool changes verdict)", exec([mpv, gHot]).code == 0)
    check("binary output equals ThermalDiag.compare text", hot.out == run(log(cpu: five, temp: [70, 70, 70, 70, 70]), log(cpu: five, temp: tFive)).text)
} else {
    print("NOTE: binary tests NOT_RUN (no tool path argument)")
}

print("TOTAL PASS \(counter.pass) FAIL \(counter.fail)")
print(counter.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(counter.fail == 0 ? 0 : 1)
