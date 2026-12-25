# W-gdb-199g-in2tinct-33 - Reject inconsistent subtitle appearance batches
state: OPEN / unclaimed

LIVE-CALLER BOUND: MetalPresenter.swift lines145/149 creates and consumes SubtitleCueConsumer. Entire subtitle source dependency set compiles. Malformed public ingress hardening, not a claim that current producer constructs mismatched cue identities.
lab: in2tinct

SubtitleCueConsumer.consume must preflight all appeared events before changing generation/sequence/reset/current slots. Cue index must equal identity.cueIndex; cue interval must be finite with end>start. Malformed batch returns false atomically, does not consume sequence, and cannot clear a valid visible cue through reset. Preserve valid same/future-generation resets, disappearance identity matching, and terminal fencing. MetalPresenter uses consumer at lines145/149. Full subtitle source dependency inputs are read-only, including prior leased sources; only delivery source is edit scope.

All listed production files compile in full; dependencies are read-only, not edit leases.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199g-in2tinct-33",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "SubtitleCueConsumer.consume must preflight all appeared events before changing generation/sequence/reset/current slots. Cue index must equal identity.cueIndex; cue interval must be finite with end>start. Malformed batch returns false atomically, does not consume sequence, and cannot clear a valid visible cue through reset. Preserve valid same/future-generation resets, disappearance identity matching, and terminal fencing. MetalPresenter uses consumer at lines145/149. Full subtitle source dependency inputs are read-only, including prior leased sources; only delivery source is edit scope.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "LIVE-CALLER BOUND: MetalPresenter.swift lines145/149 creates and consumes SubtitleCueConsumer. Entire subtitle source dependency set compiles. Malformed public ingress hardening, not a claim that current producer constructs mismatched cue identities.",
    "callee": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199g-in2tinct-33",
    "paths": [
      "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-source-inputs",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
        "block": "source1",
        "sha256": "c0def67c2c6320c899be4b612cb30e4ba4f23a327e6c05d9608e3a048cf7a6e4",
        "read_only_dependency": false
      },
      {
        "path": "Sources/GorAVSubtitles/ASSParser.swift",
        "block": "source2",
        "sha256": "4c16b99f1e1e78c7bd84346b35b0be6d670dff2df193bc9f69ac2a0ddc7d18f6",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SRTParser.swift",
        "block": "source3",
        "sha256": "49ab4d1258dc63529700a6e560ff1cefb6e287f65e267fc3f9befcafb0f5a653",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
        "block": "source4",
        "sha256": "bdf2a96b5fd4b1a09f7a7cd269304d8dcff479215cd7e75d360f1e8e8d4f36e0",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleController.swift",
        "block": "source5",
        "sha256": "7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
        "block": "source6",
        "sha256": "2311ed3052c4a66f2d7942d23624b693faa52dc509354e22fbff148aa3abaa40",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
        "block": "source7",
        "sha256": "c25b9d57173dcd41582d116ef3c480917444fa53bdd2dc80132e76b8148e6457",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitlePlan.swift",
        "block": "source8",
        "sha256": "ab71ef7425c33dfbbe93e558b8797139260fa1aff449369724fcad45b9dce696",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleSchedule.swift",
        "block": "source9",
        "sha256": "dd2afbc48525765a33777c758cb10df4b1629dfc85fd11e69fbbd896f12b2f22",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
        "block": "source10",
        "sha256": "f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
        "block": "source11",
        "sha256": "d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/VTTParser.swift",
        "block": "source12",
        "sha256": "3354ef321604169f9b3f4c926565be5e7869d54712d287d70aa53b46b0f0425f",
        "read_only_dependency": true
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
        "block": "fixtures1",
        "sha256": "ca73de002a7ea6df0372f590d1eead763fa38702b16e21455076dcf870d2dcae"
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.json",
        "block": "fixtures2",
        "sha256": "e3cdbeca7ee4205443198689d3ae55d882fc6d18c3693ddd46fd146eee6ab326"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "401e1ab91e1915c5cb832fc601b0de6f069a16a68444fc4b71cd6899262aa239",
    "last_5_lines": [
      "PASS valid batch",
      "FAIL inconsistent cue identity refused",
      "FAIL malformed reset preserves current cue",
      "FAIL refusal does not burn sequence",
      ""
    ]
  },
  "classification": "LIVE-CALLER BOUND: MetalPresenter.swift lines145/149 creates and consumes SubtitleCueConsumer. Entire subtitle source dependency set compiles. Malformed public ingress hardening, not a claim that current producer constructs mismatched cue identities."
}
```

```swift id=source1
import Foundation

/// A delivery unit, fenced by source session and seek generation. Reset is an
/// unconditional clear, even when the helper has no remembered active cue.
public struct SubtitleCueBatch: Equatable, Sendable {
    public let session: UInt64
    public let generation: UInt64
    public let sequence: UInt64
    public let reset: Bool
    public let closed: Bool
    public let events: [CueOutputEvent]
    public init(session: UInt64, generation: UInt64, sequence: UInt64, reset: Bool,
                closed: Bool = false, events: [CueOutputEvent]) {
        self.session = session; self.generation = generation; self.sequence = sequence
        self.reset = reset; self.closed = closed; self.events = events
    }
}

/// Producer used by the embedded session's real film-clock observer. Calls are
/// serialized by that session; an await must capture and recheck generation.
public struct SubtitleCueProducer: Sendable {
    public let session: UInt64
    public private(set) var generation: UInt64 = 0
    private var output: SubtitleCueOutput
    private var sequence: UInt64 = 0
    private var closed = false
    public init(session: UInt64) { self.session = session; output = SubtitleCueOutput(session: session) }
    public mutating func sample(session: UInt64, generation: UInt64, filmTime: Double,
                                controller: SubtitleController) -> SubtitleCueBatch? {
        guard !closed, session == self.session, generation == self.generation, filmTime.isFinite else { return nil }
        let events = output.sample(session: session, clock: filmTime, controller: controller)
        guard !events.isEmpty else { return nil }
        return batch(reset: false, events: events)
    }
    /// Seek/reset/replace clears are returned for immediate delivery, not discarded.
    /// Refuses generation exhaustion rather than wrapping into a stale identity.
    public mutating func advance() -> SubtitleCueBatch? {
        guard !closed, generation < UInt64.max else { return nil }
        generation += 1
        return batch(reset: true, events: output.reset())
    }
    public mutating func close() -> SubtitleCueBatch? {
        guard !closed else { return nil }
        let events = output.reset(); closed = true
        return batch(reset: true, events: events, terminal: true)
    }
    private mutating func batch(reset: Bool, events: [CueOutputEvent], terminal: Bool = false) -> SubtitleCueBatch? {
        guard sequence < UInt64.max else { return nil }
        sequence += 1
        return SubtitleCueBatch(session: session, generation: generation, sequence: sequence,
                                reset: reset, closed: terminal, events: events)
    }
}

/// Render-side state, used directly by MetalPresenter before its text-view update.
/// Future generations must begin with a reset clear. Stale disappear events never
/// clear a newer cue with a different identity. Close permanently fences a session.
public struct SubtitleCueConsumer: Sendable {
    public struct Active: Equatable, Sendable {
        public let identity: SubtitleController.CueIdentity
        public let cue: SubtitleCue
    }
    public let session: UInt64
    public private(set) var generation: UInt64 = 0
    public private(set) var primary: Active?
    public private(set) var secondary: Active?
    private var sequence: UInt64 = 0
    private var closed = false
    public init(session: UInt64) { self.session = session }
    @discardableResult
    public mutating func consume(_ batch: SubtitleCueBatch) -> Bool {
        guard !closed, batch.session == session, batch.generation >= generation,
              batch.sequence > sequence, batch.generation == generation || batch.reset else { return false }
        if batch.reset { primary = nil; secondary = nil }
        generation = batch.generation; sequence = batch.sequence
        for event in batch.events {
            switch event {
            case .appeared(let slot, let id, let cue):
                let value = Active(identity: id, cue: cue)
                if slot == .primary { primary = value } else { secondary = value }
            case .disappeared(let slot, let id):
                if slot == .primary, primary?.identity == id { primary = nil }
                if slot == .secondary, secondary?.identity == id { secondary = nil }
            }
        }
        if batch.closed { primary = nil; secondary = nil; closed = true }
        return true
    }
}

```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source3
import Foundation

/// Strict SubRip (SRT) parser (lane L5, unit u1). Typed refusals on malformed
/// input; no guessing, no partial adoption of a broken block. Spec scope:
/// positive integer index line, "HH:MM:SS,mmm --> HH:MM:SS,mmm" timing line
/// (optional coordinate tail ignored), one or more text lines, blocks split on
/// blank lines (a whitespace-only line counts as blank EVERYWHERE, including
/// inside cue text). Tolerates a UTF-8 BOM and CR/LF/CRLF endings. Inline tags
/// in cue text are kept verbatim; presentation stripping belongs to the
/// renderer.
/// Explicit boundaries (strict by design, documented per independent review):
/// the timing separator must be exactly " --> " (tabs or other spacing refuse);
/// cue indices must be positive integers but monotonic sequence is NOT required
/// (accepted deviation: file order is preserved; playback does not depend on
/// index order).
public enum SRTParser {

    public enum ParseError: Error, Equatable {
        case emptyDocument
        case badIndex(line: Int)
        case badTimingLine(line: Int)
        case badTimestamp(line: Int)
        case endNotAfterStart(line: Int)
        case missingText(line: Int)
    }

    /// Parses whole-document SRT text into cues in file order.
    public static func parse(_ content: String) throws -> [SubtitleCue] {
        var text = content
        if text.hasPrefix("\u{FEFF}") { text.removeFirst() }
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)

        var cues: [SubtitleCue] = []
        var i = 0
        var sawAnyBlock = false
        while i < lines.count {
            while i < lines.count && lines[i].trimmingCharacters(in: .whitespaces).isEmpty { i += 1 }
            guard i < lines.count else { break }
            sawAnyBlock = true
            let indexLine = i + 1 // 1-based for diagnostics
            guard isPositiveInt(lines[i]) else { throw ParseError.badIndex(line: indexLine) }
            let index = Int(lines[i])!
            i += 1
            guard i < lines.count, !lines[i].isEmpty else { throw ParseError.badTimingLine(line: i + 1) }
            let timingLine = i + 1
            let (start, end) = try parseTiming(lines[i], line: timingLine)
            i += 1
            var textLines: [String] = []
            while i < lines.count && !lines[i].trimmingCharacters(in: .whitespaces).isEmpty {
                textLines.append(lines[i])
                i += 1
            }
            // missingText points at the line where text was expected (first
            // line after the timing line), not at the timing line itself.
            guard !textLines.isEmpty else { throw ParseError.missingText(line: timingLine + 1) }
            cues.append(SubtitleCue(index: index, startSeconds: start, endSeconds: end, lines: textLines))
        }
        guard sawAnyBlock else { throw ParseError.emptyDocument }
        return cues
    }

    static func isPositiveInt(_ s: String) -> Bool {
        guard !s.isEmpty, s.allSatisfy({ $0 >= "0" && $0 <= "9" }), let v = Int(s), v > 0 else { return false }
        return true
    }

    static func parseTiming(_ line: String, line number: Int) throws -> (Double, Double) {
        let parts = line.components(separatedBy: " --> ")
        guard parts.count == 2 else { throw ParseError.badTimingLine(line: number) }
        guard let start = parseTimestamp(parts[0]) else { throw ParseError.badTimestamp(line: number) }
        // Optional coordinate tail after the end timestamp (" X1:a X2:b Y1:c Y2:d").
        let endToken = parts[1].split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        guard let end = parseTimestamp(endToken) else { throw ParseError.badTimestamp(line: number) }
        guard end > start else { throw ParseError.endNotAfterStart(line: number) }
        return (start, end)
    }

    /// "HH:MM:SS,mmm" - hours any non-negative integer, mm/ss two digits < 60,
    /// milliseconds exactly three digits. Comma is the only accepted separator.
    static func parseTimestamp(_ s: String) -> Double? {
        let hms = s.split(separator: ":", omittingEmptySubsequences: false)
        guard hms.count == 3 else { return nil }
        guard !hms[0].isEmpty, hms[0].allSatisfy({ $0 >= "0" && $0 <= "9" }), let hh = Int(hms[0]) else { return nil }
        guard hms[1].count == 2, hms[1].allSatisfy({ $0 >= "0" && $0 <= "9" }), let mm = Int(hms[1]), mm >= 0, mm < 60 else { return nil }
        let sm = hms[2].split(separator: ",", omittingEmptySubsequences: false)
        guard sm.count == 2 else { return nil }
        guard sm[0].count == 2, sm[0].allSatisfy({ $0 >= "0" && $0 <= "9" }), let ss = Int(sm[0]), ss >= 0, ss < 60 else { return nil }
        guard sm[1].count == 3, sm[1].allSatisfy({ $0 >= "0" && $0 <= "9" }), let ms = Int(sm[1]) else { return nil }
        return Double(hh) * 3600 + Double(mm) * 60 + Double(ss) + Double(ms) / 1000
    }
}

```

```swift id=source4
import Foundation

/// R7 (arch-195b): external subtitle auto-load discovery. Given a playing
/// video's local path, finds sibling sidecar files: exact-basename matches
/// (movie.srt next to movie.mp4) and language-tagged matches (movie.en.srt).
/// Deterministic order: exact basename first, then tagged matches sorted by
/// tag. Unknown extensions are never returned (they fail at load time as
/// typed refusals via SubtitleTrack.load). Discovery only; no parsing here.
public enum SubtitleAutoLoad {

    public static let extensions: Set<String> = ["srt", "ass", "ssa"]

    public struct Candidate: Equatable, Sendable {
        public let path: String
        /// nil for an exact-basename match; otherwise the tag between the
        /// video basename and the extension (usually a language code).
        public let tag: String?
        public let format: String
        public init(path: String, tag: String?, format: String) {
            self.path = path
            self.tag = tag
            self.format = format
        }
    }

    /// Deterministic candidates for `videoPath`. Returns [] when the video
    /// path has no usable basename or the directory cannot be listed; an
    /// empty result is a fact (no sidecars), never an error.
    public static func discover(forVideoPath videoPath: String) -> [Candidate] {
        let ns = videoPath as NSString
        let dir = ns.deletingLastPathComponent
        let base = ns.deletingPathExtension as NSString
        let baseName = base.lastPathComponent
        guard !baseName.isEmpty else { return [] }
        let listDir = dir.isEmpty ? "." : dir
        guard let entries = try? FileManager.default.contentsOfDirectory(atPath: listDir) else { return [] }
        var exact: [Candidate] = []
        var tagged: [Candidate] = []
        for entry in entries {
            let e = entry as NSString
            let ext = e.pathExtension.lowercased()
            guard extensions.contains(ext) else { continue }
            let nameNoExt = e.deletingPathExtension
            let full = listDir == "." ? entry : (listDir as NSString).appendingPathComponent(entry)
            let format = ext == "ssa" ? "ass" : ext
            if nameNoExt == baseName {
                exact.append(Candidate(path: full, tag: nil, format: format))
            } else if nameNoExt.hasPrefix(baseName + ".") {
                let tag = String(nameNoExt.dropFirst(baseName.count + 1))
                guard !tag.isEmpty else { continue }
                tagged.append(Candidate(path: full, tag: tag, format: format))
            }
        }
        return exact.sorted { $0.path < $1.path } + tagged.sorted { $0.path < $1.path }
    }
}

```

```swift id=source5
import Foundation

/// R7 (arch-195b): primary/secondary text cue selection with per-slot delay,
/// across seeks and reset. The schedule lookup is stateless, so a seek needs
/// no reload: cue identity (trackContentID, cue.index) survives any number of
/// seeks because the track content never changes under the controller.
public struct SubtitleController: Equatable, Sendable {

    public enum Slot: Equatable, Sendable { case primary, secondary }

    /// Identity of the currently displayed cue: stable across seeks, changes
    /// only when track content changes (a different file or a reload).
    public struct CueIdentity: Equatable, Sendable {
        public let trackContentID: UInt64
        public let cueIndex: Int
        public init(trackContentID: UInt64, cueIndex: Int) {
            self.trackContentID = trackContentID
            self.cueIndex = cueIndex
        }
    }

    public private(set) var primary: SubtitleTrack.Track?
    public private(set) var secondary: SubtitleTrack.Track?
    /// Seconds added to the cue timeline per slot: a positive delay shows cues
    /// later (query time minus delay). Default 0.
    public private(set) var primaryDelay: Double = 0
    public private(set) var secondaryDelay: Double = 0
    /// Set false to hide a slot without unloading it (mpv sub-visibility).
    public private(set) var primaryVisible = true
    public private(set) var secondaryVisible = true

    private var primaryContentID: UInt64 = 0
    private var secondaryContentID: UInt64 = 0
    private var primarySchedule: SubtitleSchedule?
    private var secondarySchedule: SubtitleSchedule?

    public init() {}

    public mutating func selectPrimary(_ track: SubtitleTrack.Track) {
        primary = track
        primarySchedule = SubtitleSchedule(cues: track.cues)
        primaryContentID = SubtitlePlanContentID.compute(cues: track.cues, styles: track.styles, playResX: track.playResX, playResY: track.playResY, unsupportedOverrides: track.unsupportedOverrides, skippedStyles: track.skippedStyles)
        primaryVisible = true
    }

    public mutating func selectSecondary(_ track: SubtitleTrack.Track) {
        secondary = track
        secondarySchedule = SubtitleSchedule(cues: track.cues)
        secondaryContentID = SubtitlePlanContentID.compute(cues: track.cues, styles: track.styles, playResX: track.playResX, playResY: track.playResY, unsupportedOverrides: track.unsupportedOverrides, skippedStyles: track.skippedStyles)
        secondaryVisible = true
    }

    public mutating func setDelay(_ seconds: Double, slot: Slot) {
        guard seconds.isFinite else { return }
        switch slot {
        case .primary: primaryDelay = seconds
        case .secondary: secondaryDelay = seconds
        }
    }

    public mutating func setVisible(_ visible: Bool, slot: Slot) {
        switch slot {
        case .primary: primaryVisible = visible
        case .secondary: secondaryVisible = visible
        }
    }

    /// Reset selection state: secondary unloaded, delays zeroed, both slots
    /// visible. The primary track stays loaded (mpv sub-reset semantics: the
    /// current external file remains the selected one).
    public mutating func reset() {
        secondary = nil
        secondarySchedule = nil
        secondaryContentID = 0
        primaryDelay = 0
        secondaryDelay = 0
        primaryVisible = true
        secondaryVisible = true
    }

    /// Active cue for one slot at film time `t` (delay applied). nil when the
    /// slot is empty, hidden, or no cue covers the shifted time.
    public func activeCue(at t: Double, slot: Slot) -> SubtitleCue? {
        switch slot {
        case .primary:
            guard primaryVisible, let s = primarySchedule else { return nil }
            return s.activeCue(at: t - primaryDelay)
        case .secondary:
            guard secondaryVisible, let s = secondarySchedule else { return nil }
            return s.activeCue(at: t - secondaryDelay)
        }
    }

    /// Identity of the active cue for one slot at film time `t`.
    public func activeCueIdentity(at t: Double, slot: Slot) -> CueIdentity? {
        guard let cue = activeCue(at: t, slot: slot) else { return nil }
        let tid = slot == .primary ? primaryContentID : secondaryContentID
        return CueIdentity(trackContentID: tid, cueIndex: cue.index)
    }
}

```

```swift id=source6
import Foundation

/// One timed subtitle cue over the half-open interval [startSeconds, endSeconds).
/// Format-neutral: produced by the SRT (L5) and ASS (L6) parsers and consumed
/// by the future presenter hook (trunk-owned wiring, block-78 L8 allocation:
/// Sources/GorAVSubtitles is a new path; no trunk files touched here).
public struct SubtitleCue: Equatable, Sendable {
    public let index: Int
    public let startSeconds: Double
    public let endSeconds: Double
    public let lines: [String]
    /// ASS Dialogue Style association, preserved for the future renderer.
    /// nil for SRT and for ASS events whose Format carries no Style field.
    /// This is an association record, not styling support.
    public let styleName: String?

    public init(index: Int, startSeconds: Double, endSeconds: Double, lines: [String], styleName: String? = nil) {
        self.index = index
        self.startSeconds = startSeconds
        self.endSeconds = endSeconds
        self.lines = lines
        self.styleName = styleName
    }

    /// Cue text with original line breaks.
    public var text: String { lines.joined(separator: "\n") }

    /// Membership test on the half-open interval; inverted cues hold nothing.
    public func contains(seconds t: Double) -> Bool {
        t >= startSeconds && t < endSeconds
    }
}

```

```swift id=source7
import Foundation

// Row 195b-56 (arch-195b): clock/session-fenced subtitle cue output. Sits
// Cue transition helper. SubtitleCueDelivery adds generation-tagged transport;
// the embedded session samples its film clock and MetalPresenter consumes batches.
// Sits between SubtitleController (selection state) and the renderer: per clock
// sample it emits typed appear/disappear events, emit-on-change only, fenced
// to one session, with the same one-clock rule as the timePos gate (a
// non-finite clock sample never advances or corrupts output state).

public enum CueOutputEvent: Equatable, Sendable {
    /// A cue became active for the slot. Carries the cue for direct render.
    case appeared(slot: SubtitleController.Slot, identity: SubtitleController.CueIdentity, cue: SubtitleCue)
    /// The slot's active cue ended (left its window) or was replaced.
    case disappeared(slot: SubtitleController.Slot, identity: SubtitleController.CueIdentity)
}

public struct SubtitleCueOutput: Sendable {

    public struct Counters: Equatable, Sendable {
        public var appeared = 0
        public var disappeared = 0
        /// Samples refused because the clock was non-finite.
        public var skippedNonFiniteClock = 0
        /// Samples refused because they carried another session.
        public var fencedSamples = 0
        /// Samples that changed nothing (steady state, no events).
        public var steady = 0
        /// reset() transitions that emitted clears for active slots.
        public var resets = 0
        public init() {}
    }

    public let session: UInt64
    public private(set) var counters = Counters()
    private var currentPrimary: SubtitleController.CueIdentity?
    private var currentSecondary: SubtitleController.CueIdentity?

    public init(session: UInt64) { self.session = session }

    /// Return explicit clears before dropping state. The caller must deliver
    /// these to its consumer or an old cue can remain visible through a seek.
    @discardableResult
    public mutating func reset() -> [CueOutputEvent] {
        var events: [CueOutputEvent] = []
        if let currentPrimary { events.append(.disappeared(slot: .primary, identity: currentPrimary)) }
        if let currentSecondary { events.append(.disappeared(slot: .secondary, identity: currentSecondary)) }
        counters.disappeared += events.count
        currentPrimary = nil
        currentSecondary = nil
        counters.resets += 1
        return events
    }

    /// One clock sample -> zero or more events. Order within a sample:
    /// disappeared events precede the appeared event that replaces them.
    @discardableResult
    public mutating func sample(session: UInt64, clock: Double,
                                controller: SubtitleController) -> [CueOutputEvent] {
        guard session == self.session else {
            counters.fencedSamples += 1
            return []
        }
        guard clock.isFinite else {
            counters.skippedNonFiniteClock += 1
            return []
        }
        var events: [CueOutputEvent] = []
        for slot in [SubtitleController.Slot.primary, .secondary] {
            let now = controller.activeCueIdentity(at: clock, slot: slot)
            let was = slot == .primary ? currentPrimary : currentSecondary
            guard now != was else { continue }
            if let was {
                events.append(.disappeared(slot: slot, identity: was))
                counters.disappeared += 1
            }
            if let now, let cue = controller.activeCue(at: clock, slot: slot) {
                events.append(.appeared(slot: slot, identity: now, cue: cue))
                counters.appeared += 1
            }
            if slot == .primary { currentPrimary = now } else { currentSecondary = now }
        }
        if events.isEmpty { counters.steady += 1 }
        return events
    }
}

```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source9
import Foundation

/// Time-ordered cue schedule with structural validation (lanes L5/L6, u2).
/// Pure model: the presenter hook (peer lane, interface pin pending) consumes
/// activeCue(at:). File order is preserved; structural issues are reported,
/// not silently repaired.
public struct SubtitleSchedule: Equatable, Sendable {

    public enum Issue: Equatable, Sendable {
        case outOfOrder(index: Int)          // start earlier than the previous cue's start
        case overlap(index: Int, previous: Int) // starts inside the previous cue's interval
    }

    public let cues: [SubtitleCue]
    public let issues: [Issue]

    public init(cues: [SubtitleCue]) {
        var found: [Issue] = []
        var maxStart = -Double.infinity
        for i in 0..<cues.count {
            // Out-of-order vs the running maximum start, not just the previous
            // cue: an early cue after several later ones is still flagged.
            if cues[i].startSeconds < maxStart {
                found.append(.outOfOrder(index: cues[i].index))
            }
            maxStart = max(maxStart, cues[i].startSeconds)
            // Overlap against EVERY earlier cue, not only the adjacent one:
            // out-of-order input can hide non-adjacent interval intersections.
            for j in 0..<i where cues[j].startSeconds < cues[i].endSeconds
                    && cues[i].startSeconds < cues[j].endSeconds {
                found.append(.overlap(index: cues[i].index, previous: cues[j].index))
            }
        }
        self.cues = cues
        self.issues = found
    }

    /// The active cue with the LATEST start whose half-open interval holds t,
    /// or nil. File order is irrelevant to the result (overlapping cues resolve
    /// to the latest-starting one; stacked rendering is a presenter decision,
    /// not a model one).
    public func activeCue(at t: Double) -> SubtitleCue? {
        var best: SubtitleCue? = nil
        for cue in cues where cue.contains(seconds: t) {
            if best == nil || cue.startSeconds > best!.startSeconds { best = cue }
        }
        return best
    }
}

```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source11
import Foundation

/// Sidecar subtitle track loader (lanes L5/L6, unit u2): picks the parser by
/// file extension (.srt, .ass, .ssa) and returns cues plus the optional ASS
/// style table. Unknown extensions and unreadable files are typed refusals,
/// never silent fallbacks. Pure loader; no playback or rendering here.
public enum SubtitleTrack {

    public enum LoadError: Error, Equatable {
        case unknownFormat(path: String)
        case unreadable(path: String)
    }

    public struct Track: Equatable, Sendable {
        public let format: String // "srt" or "ass" (.ssa normalizes to "ass")
        public let cues: [SubtitleCue]
        public let styles: [ASSParser.Style]
        /// ASS override blocks detected during load: UNSUPPORTED rendering
        /// instructions, reported, never silently stripped. Empty for SRT.
        public let unsupportedOverrides: [ASSParser.OverrideReport]
        /// ASS Style rows that failed parsing during load: caller-visible at
        /// the loader entry point too, never dropped between parser and
        /// consumer. Empty for SRT.
        public let skippedStyles: [ASSParser.SkippedStyle]
        /// ASS PlayRes layout reference frame; nil for SRT or when absent.
        public let playResX: Int?
        public let playResY: Int?

        public init(format: String, cues: [SubtitleCue], styles: [ASSParser.Style],
                    unsupportedOverrides: [ASSParser.OverrideReport],
                    skippedStyles: [ASSParser.SkippedStyle], playResX: Int?, playResY: Int?) {
            self.format = format
            self.cues = cues
            self.styles = styles
            self.unsupportedOverrides = unsupportedOverrides
            self.skippedStyles = skippedStyles
            self.playResX = playResX
            self.playResY = playResY
        }
    }

    public static func load(path: String) throws -> Track {
        let ext = (path as NSString).pathExtension.lowercased()
        guard ext == "srt" || ext == "ass" || ext == "ssa" else { throw LoadError.unknownFormat(path: path) }
        guard let data = FileManager.default.contents(atPath: path), let text = String(data: data, encoding: .utf8) else {
            throw LoadError.unreadable(path: path)
        }
        if ext == "srt" {
            return Track(format: "srt", cues: try SRTParser.parse(text), styles: [],
                         unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
        }
        let doc = try ASSParser.parse(text)
        return Track(format: "ass", cues: doc.cues, styles: doc.styles,
                     unsupportedOverrides: doc.unsupportedOverrides, skippedStyles: doc.skippedStyles,
                     playResX: doc.playResX, playResY: doc.playResY)
    }
}

```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import sys,json,subprocess,tempfile,os,shutil,resource
resource.setrlimit(resource.RLIMIT_CORE,(0,0))
ROOT=Path(__file__).resolve().parents[5 if 'archive/gor/Tests' in str(Path(__file__)) else 3]
cfg=json.loads(Path(__file__).with_suffix('.json').read_text())
swift=os.environ.get('SWIFTC') or shutil.which('swiftc')
if not swift:print('NOT_RUN compiler absent');sys.exit(77)
def declaration(s,marker):
 start=s.index(marker);i=s.index('{',start)+1;depth=1
 while depth:
  if s[i]=='{':depth+=1
  elif s[i]=='}':depth-=1
  i+=1
 return s[start:i]
with tempfile.TemporaryDirectory() as td:
 td=Path(td);inputs=[]
 if cfg['markers']:
  s=(ROOT/cfg['source']).read_text();selected='\n'.join(declaration(s,m) for m in cfg['markers'])
  if cfg['wrapper']:selected=cfg['wrapper']+' {\n'+('private let fenceLock = NSLock()\nprivate var fence: SeekFenceBinding?\npublic init() {}\n' if cfg['source'].endswith('ShellSeekBridge.swift') else '')+selected+'\n}'
  source=td/'Production.swift';source.write_text('import Foundation\n'+cfg['support']+'\n'+selected+'\n');inputs=[str(source)]
 else:
  inputs=[str(ROOT/cfg['source'])]+[str(ROOT/p) for p in cfg['deps']]
  if cfg['support']:
   source=td/'Support.swift';source.write_text('import Foundation\n'+cfg['support']+'\n');inputs.append(str(source))
 main=td/'main.swift';main.write_text((source.read_text()+'\n' if cfg['source'].endswith('ArchiveLibrary.swift') else '')+cfg['test_source']);exe=td/'test'
 if cfg['source'].endswith('ArchiveLibrary.swift'):inputs=[]
 c=subprocess.run([swift]+inputs+[str(main),'-o',str(exe)],capture_output=True,text=True,timeout=90);print('compile_exit='+str(c.returncode));print(c.stdout+c.stderr)
 if c.returncode:sys.exit(2)
 c=subprocess.run([str(exe)],capture_output=True,text=True,timeout=30);print('semantic_exit='+str(c.returncode));print(c.stdout+c.stderr);sys.exit(0 if c.returncode==0 else 1)

```

```json id=fixtures2
{
  "source": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
  "markers": [],
  "wrapper": "",
  "support": "",
  "deps": [
    "Sources/GorAVSubtitles/ASSParser.swift",
    "Sources/GorAVSubtitles/SRTParser.swift",
    "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
    "Sources/GorAVSubtitles/SubtitleController.swift",
    "Sources/GorAVSubtitles/SubtitleCue.swift",
    "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
    "Sources/GorAVSubtitles/SubtitlePlan.swift",
    "Sources/GorAVSubtitles/SubtitleSchedule.swift",
    "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
    "Sources/GorAVSubtitles/SubtitleTrack.swift",
    "Sources/GorAVSubtitles/VTTParser.swift"
  ],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nvar c=SubtitleCueConsumer(session:1)\nlet id=SubtitleController.CueIdentity(trackContentID:1,cueIndex:1)\nlet good=SubtitleCue(index:1,startSeconds:0,endSeconds:2,lines:[\"good\"])\ncheck(c.consume(SubtitleCueBatch(session:1,generation:0,sequence:1,reset:true,events:[.appeared(slot:.primary,identity:id,cue:good)])),\"valid batch\")\nlet bad=SubtitleCue(index:2,startSeconds:0,endSeconds:2,lines:[\"bad\"])\ncheck(!c.consume(SubtitleCueBatch(session:1,generation:0,sequence:2,reset:true,events:[.appeared(slot:.primary,identity:id,cue:bad)])),\"inconsistent cue identity refused\")\ncheck(c.primary?.cue == good,\"malformed reset preserves current cue\")\ncheck(c.consume(SubtitleCueBatch(session:1,generation:0,sequence:2,reset:false,events:[])),\"refusal does not burn sequence\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
PASS valid batch
FAIL inconsistent cue identity refused
FAIL malformed reset preserves current cue
FAIL refusal does not burn sequence


```


Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Read-only caller bindings independently checked at cf3: ShellFrameSource ledger/bridge; MetalPresenter cue consumer; FFmpegSoftwareDecoder demux policy/lease table. B32 reduced wrapper/provider double and B31/B34 declaration extraction only, no full module claim. B33-35 malformed ingress hardening, not observed runtime incidents. Single production path plus own test, no adoption or runtime closure.
