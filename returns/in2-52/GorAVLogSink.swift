// GorAVLogSink.swift (in2-52, backlog G-001 M1a-1). Pure, Foundation only.
// The seam between the log formatters (GorAVLogLines) and wherever the line
// goes. A sink takes one finished line, with no trailing newline, and does
// whatever the host wants with it (logger, file, test buffer).
//
// Default sink: prints the line to stdout with the newline `print` adds.
// The name gorAVDefaultLogSink is the lab's choice, change it freely.
import Foundation

public typealias GorAVLogSink = @Sendable (String) -> Void

public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }
