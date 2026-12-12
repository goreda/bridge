// seek-funnel-tests/main.swift
// The seek funnel and the product gate comparison, pinned from source on a Linux host.
// Uses: GorAVPlaybackCore
// Engine: none

import Foundation
import GorAVPlaybackCore

// The shell's seek entry lives behind the AppKit guard, so a Linux host cannot
// construct it. What it CAN do is read the two files that carry the wiring and
// fail when either one moves: the session must reach the seek leg through
// session.seek -> SeekLegDriver -> seekBegan, and the driver there must be built
// with .greaterThan, the F1 product comparison. Both are pinned here, plus the
// comparison semantics the driver hands to the machine.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) {
    if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") }
}

let root: URL = {
    if CommandLine.arguments.count > 1 {
        return URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    }
    // #filePath is <root>/Sources/seek-funnel-tests/main.swift
    return URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
}()

func source(_ relative: String) -> String? {
    try? String(contentsOf: root.appendingPathComponent(relative), encoding: .utf8)
}

/// Line and block comments removed, so a pin reads code only. The session
/// names .atLeast in a comment that explains the F1 ruling; that comment is
/// documentation, not wiring.
func code(_ text: String) -> String {
    var out: [String] = []
    var inBlock = false
    for line in text.components(separatedBy: "\n") {
        var kept = ""
        var i = line.startIndex
        var inString = false
        while i < line.endIndex {
            let c = line[i]
            let next = line.index(after: i) < line.endIndex ? line[line.index(after: i)] : " "
            if inBlock {
                if c == "*" && next == "/" { inBlock = false; i = line.index(i, offsetBy: 2); continue }
                i = line.index(after: i); continue
            }
            if inString {
                kept.append(c)
                if c == "\"" { inString = false }
                i = line.index(after: i); continue
            }
            if c == "\"" { inString = true; kept.append(c); i = line.index(after: i); continue }
            if c == "/" && next == "/" { break }
            if c == "/" && next == "*" { inBlock = true; i = line.index(i, offsetBy: 2); continue }
            kept.append(c)
            i = line.index(after: i)
        }
        out.append(kept)
    }
    return out.joined(separator: "\n")
}

func occurrences(_ needle: String, in text: String) -> Int {
    guard !needle.isEmpty else { return 0 }
    var count = 0, from = text.startIndex
    while let r = text.range(of: needle, range: from..<text.endIndex) {
        count += 1
        from = r.upperBound
    }
    return count
}

func offset(_ needle: String, in text: String) -> Int? {
    guard let r = text.range(of: needle) else { return nil }
    return text.distance(from: text.startIndex, to: r.lowerBound)
}

/// Body of `public func <name>` up to the next member declaration at the same
/// indentation, so a call site can be proved to sit inside the seek entry.
func memberBody(_ signature: String, in text: String) -> String? {
    guard let start = offset(signature, in: text) else { return nil }
    let rest = String(text.dropFirst(start + signature.count))
    let stopMarkers = ["\n    public func ", "\n    func ", "\n    private func ", "\n    public var ",
                       "\n    @discardableResult"]
    var stop = rest.count
    for marker in stopMarkers {
        if let r = rest.range(of: marker) {
            stop = min(stop, rest.distance(from: rest.startIndex, to: r.lowerBound))
        }
    }
    return String(rest.prefix(stop))
}

// MARK: - The session funnel

let sessionPath = "Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift"
if let sessionRaw = source(sessionPath) {
    let session = code(sessionRaw)
    let driverConstruction = "SeekLegDriver("
    let gateArgument = "gatePollComparison: .greaterThan)"
    let seekBeganCall = "seekLegDriver?.seekBegan(seconds: seconds, cumulative: seekLegLastCounters)"
    let seekEntry = "public func seek(toSeconds seconds: Double) async throws {"

    check("session constructs SeekLegDriver exactly once", occurrences(driverConstruction, in: session) == 1)
    check("session builds the driver with gatePollComparison: .greaterThan",
          occurrences(gateArgument, in: session) == 1)
    check("session code never names .atLeast", occurrences(".atLeast", in: session) == 0)
    check("session never constructs SeekLandingStateMachine itself (the driver owns the machine)",
          occurrences("SeekLandingStateMachine(", in: session) == 0)
    check("session starts the seek leg through the driver exactly once",
          occurrences(seekBeganCall, in: session) == 1)
    check("session reaches the driver only through the seekLegDriver property",
          occurrences("seekLegDriver?.seekBegan(", in: session) == 1)
    check("session has exactly one absolute seek entry",
          occurrences(seekEntry, in: session) == 1)

    if let body = memberBody(seekEntry, in: session) {
        check("the driver is constructed inside seek(toSeconds:)", body.contains(driverConstruction))
        check("gatePollComparison: .greaterThan is the argument inside seek(toSeconds:)",
              body.contains(gateArgument))
        check("seekBegan is called inside seek(toSeconds:)",
              body.contains(seekBeganCall))
    } else {
        check("seek(toSeconds:) body is readable", false)
    }

    if let relativeBody = memberBody("public func seek(bySeconds delta: Double) async throws {", in: session) {
        check("relative seek resolves to the absolute entry, no second path",
              relativeBody.contains("try await seek(toSeconds: target)"))
    } else {
        check("seek(bySeconds:) body is readable", false)
    }
} else {
    check("session source is readable at \(sessionPath)", false)
}

// MARK: - The comparison defaults and the one place it becomes arithmetic

let machinePath = "Sources/GorAVPlaybackCore/SeekLandingStateMachine.swift"
if let machineRaw = source(machinePath) {
    let machine = code(machineRaw)
    check("machine type default is .greaterThan",
          occurrences("gatePollComparison: GatePollComparison = .greaterThan", in: machine) == 1)
    check("the gate window comparison has one arithmetic site, strict unless .atLeast is explicit",
          occurrences("gatePollComparison == .atLeast ? (elapsed >= gateWindowSeconds) : (elapsed > gateWindowSeconds)",
                      in: machine) == 1)
} else {
    check("machine source is readable at \(machinePath)", false)
}

let driverPath = "Sources/GorAVPlaybackCore/SeekLegDriver.swift"
if let driverRaw = source(driverPath) {
    let driver = code(driverRaw)
    check("driver default is .greaterThan",
          occurrences("gatePollComparison: GatePollComparison = .greaterThan", in: driver) == 1)
    check("driver always passes the comparison to the machine",
          occurrences("gatePollComparison: gatePollComparison)", in: driver) == 1)
} else {
    check("driver source is readable at \(driverPath)", false)
}

// MARK: - Runtime: the comparison the driver actually hands the machine

struct Recorder: SeekLegEffectPerformer {
    func performSeekLegEffects(_ effects: [SeekLegEffect]) {}
}

let productDefault = SeekLegDriver(performer: Recorder())
check("a driver built without the argument still carries .greaterThan",
      productDefault.machine.gatePollComparison == .greaterThan)

let productWiring = SeekLegDriver(performer: Recorder(), parkedVideo: false,
                                  gatePollComparison: .greaterThan)
check("the product call shape (parkedVideo plus .greaterThan) reaches the machine",
      productWiring.machine.gatePollComparison == .greaterThan)

let fixture = SeekLegDriver(performer: Recorder(), gatePollComparison: .atLeast)
check("an explicit .atLeast is still honoured for the RUN4 fixture",
      fixture.machine.gatePollComparison == .atLeast)

print("seek-funnel-tests: \(passed) PASS, \(failed) FAIL (source pins plus driver comparison; native seek run is not claimed)")
if failed != 0 { exit(1) }
