// GorAVLogSink.swift. Pure, Foundation only. Sink for the [gorav] one-line
// records; the default sink writes one line per record on standard output.
import Foundation

public typealias GorAVLogSink = @Sendable (String) -> Void

extension GorAVLogLines {
    /// Default sink: one line per record on standard output.
    public static let defaultSink: GorAVLogSink = { line in print(line) }
}
