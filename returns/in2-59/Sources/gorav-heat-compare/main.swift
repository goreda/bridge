import Foundation

// usage: gorav-heat-compare <gorav-log> <mpv-log>
// Prints only labels, counts and numbers. Never prints a path or any log text.
func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(ThermalDiag.ExitCode.usage)
}
let args = CommandLine.arguments
guard args.count == 3 else { fail("usage: gorav-heat-compare <gorav-log> <mpv-log>") }
func load(_ path: String, _ label: String) -> String {
    guard let data = FileManager.default.contents(atPath: path) else { fail("cannot read \(label) log") }
    return String(decoding: data, as: UTF8.self)
}
let report = ThermalDiag.compare(goravLog: load(args[1], "gorav"), mpvLog: load(args[2], "mpv"))
FileHandle.standardOutput.write(Data(report.text.utf8))
exit(report.exitCode)
