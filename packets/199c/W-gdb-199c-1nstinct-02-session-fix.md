# W-gdb-199c-1nstinct-02-session-fix - Preserve original subtitle selection context
state: OPEN / requires session-API lease coordination
lab: 1nstinct

Make selection receipts originate from the original selection operation/context, never by accepting an arbitrary old selection and stamping live sourcePath/generation. Add a context-bound result/receipt API that captures original source revision, request ticket and slot before any await and returns the receipt atomically with the selection result. Refuse stale receipts after source replacement, seek/reset, close and superseding same-slot selection. Preserve normal source selection, real SRT parsing and primary/secondary isolation. Do not assert caller discipline as API enforcement. If retaining selectionReceipt(for:) for compatibility, document it as unsafe legacy conversion and ensure consumers cannot mistake its output for a proven current selection receipt; explain migration explicitly.

Session-API scope: this defect is in SubtitleSidecarSession.swift, not the open02 SubtitleTrack serialization fix or03 SubtitleController generation fix. This packet requests a separate coordinator-approved session-file lease. Do not concurrently edit that file under old A02. SubtitleTrack, SubtitleController, host call sites and receipt-schema consumers are read-only dependencies, not edit leases. If actual enforcement needs a caller or another file, return the exact proposed interface/path and stop that extension for coordination. A model-only session patch cannot claim end-to-end producer adoption.

The starter deliberately reproduces the old unsafe conversion using real pinned discovery, SRT parser and cue producer, not lab fixtures. It creates A media plus A.srt, obtains actual A selection, replaces with B, and demonstrates that restamping old outcome returns a receipt that claims current B. The fix writer must bind this scenario to the new context-preserving API, plus async replacement, seek/reset/close and slot-isolation tests. Do not merely change the reproducer or compare file paths in place of preserving origin.

PATH-CONTRACT: fixtures -> Tests/Fixtures, kits -> archive/kits. No directory moves; no host, native, serialization or controller edits. Test-only returns count0. No production/delivery ref changes. English only. G0901 was an untrusted lab lead, independently reproduced here against the exact imported02 source pin. Full-provider package/native/UI/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199c-1nstinct-02-session-fix",
  "lab": "1nstinct",
  "product_repo": "goreda/gorav",
  "product_sha": "4c70ecfc3b03de936723a6cc65700458136690e0",
  "scope": "product-fix",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
      "excerpt_block": "source10"
    }
  ],
  "test": {
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1; writer must replace free restamping with context-bound receipt API and adapt test to preserved original context. Full source module build and producer integration still required."
  },
  "target": {
    "branch": "lane/lab-a-W-gdb-199c-1nstinct-02-session-fix",
    "paths": [
      "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
      "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
      "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "4c70ecfc3b03de936723a6cc65700458136690e0",
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "whole-subtitle-source-set semantic-red-starter",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "FAIL old A selection restamped as current B",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/ASSParser.swift",
        "block": "source1",
        "sha256": "4c16b99f1e1e78c7bd84346b35b0be6d670dff2df193bc9f69ac2a0ddc7d18f6",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SRTParser.swift",
        "block": "source2",
        "sha256": "49ab4d1258dc63529700a6e560ff1cefb6e287f65e267fc3f9befcafb0f5a653",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
        "block": "source3",
        "sha256": "bdf2a96b5fd4b1a09f7a7cd269304d8dcff479215cd7e75d360f1e8e8d4f36e0",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleController.swift",
        "block": "source4",
        "sha256": "7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
        "block": "source5",
        "sha256": "2311ed3052c4a66f2d7942d23624b693faa52dc509354e22fbff148aa3abaa40",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
        "block": "source6",
        "sha256": "c0def67c2c6320c899be4b612cb30e4ba4f23a327e6c05d9608e3a048cf7a6e4",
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
        "sha256": "8a3c2d081d4ef43600986a3fbf4f8023390f2f0788fa2839c5fed9f642f0d719",
        "read_only_dependency": false
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
        "block": "source11",
        "sha256": "ce40f8a2a0276b340224dd5bebacd286b72778795d7aed2ef8c4fe27a0cba554",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/VTTParser.swift",
        "block": "source12",
        "sha256": "3354ef321604169f9b3f4c926565be5e7869d54712d287d70aa53b46b0f0425f",
        "read_only_dependency": true
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
        "block": "fixtures1",
        "sha256": "c22d91cea929a580a5bd4370d811635f62769534914b678a0f3b4b380f717b9e"
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.json",
        "block": "fixtures2",
        "sha256": "d298ae4dfc0fef40ac551548f1d617d04d37cb1d2cee5ad4e040ca345a1764bb"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "2c14d1e77a6958bfe1fdfe174ebcd29159a2b41fdf11988ba50500aa5cc2d305",
    "last_5_lines": [
      "compile_exit=0",
      "",
      "semantic_exit=1",
      "FAIL old A selection restamped as current B",
      ""
    ],
    "receipt_sha256": "2024380fc5c3f6c5aba9da67432b323ae850ca8d5a871278efa2221fbf3ebf9d"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source2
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

```swift id=source3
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

```swift id=source4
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

```swift id=source5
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

```swift id=source6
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
        /// Stable local-sidecar identifier: FNV-1a over format plus every cue's
        /// timing and text. Stable across reloads of the same file content.
        public let sidecarID: String

        public init(format: String, cues: [SubtitleCue], styles: [ASSParser.Style],
                    unsupportedOverrides: [ASSParser.OverrideReport],
                    skippedStyles: [ASSParser.SkippedStyle], playResX: Int?, playResY: Int?,
                    sidecarID: String? = nil) {
            self.format = format
            self.cues = cues
            self.styles = styles
            self.unsupportedOverrides = unsupportedOverrides
            self.skippedStyles = skippedStyles
            self.playResX = playResX
            self.playResY = playResY
            self.sidecarID = sidecarID ?? SubtitleTrack.stableSidecarID(format: format, cues: cues)
        }
    }

    /// Stable local-sidecar identifier: FNV-1a over the format and the full cue
    /// list (index, start/end milliseconds, text). Content-addressed, so a file
    /// move keeps the ID and a content edit changes it.
    public static func stableSidecarID(format: String, cues: [SubtitleCue]) -> String {
        var hash: UInt64 = 14695981039346656037
        func mix(_ text: String) { for byte in text.utf8 { hash ^= UInt64(byte); hash = hash &* 1099511628211 } }
        mix(format)
        for cue in cues {
            // cue.index is a proven field; String(describing:) covers the full
            // cue value without depending on unexposed timing field names.
            mix("\(cue.index)|")
            mix(String(describing: cue))
        }
        return String(format: "%016llx", hash)
    }

    /// Embedded-subtitle support, distinct from sidecar loading: text-based
    /// embedded codecs are supported; image-based ones are a named refusal.
    public enum EmbeddedSupport: Equatable, Sendable {
        case supported
        case unsupported(codec: String)
    }

    /// Classifies an embedded subtitle codec. Distinguishes unsupported embedded
    /// subtitles (PGS/DVB/DVB teletext-style image codecs) from text ones.
    public static func embeddedSupport(codec: String) -> EmbeddedSupport {
        switch codec.lowercased() {
        case "subrip", "mov_text", "webvtt", "ass", "ssa", "srt", "text", "subviewer", "microdvd":
            return .supported
        default:
            return .unsupported(codec: codec)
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
import os,subprocess,tempfile,sys,json,shutil,resource
resource.setrlimit(resource.RLIMIT_CORE,(0,0))
HERE=Path(__file__).resolve().parent
cfg=json.loads(Path(__file__).with_suffix('.json').read_text())
swift=os.environ.get('SWIFTC') or shutil.which('swiftc')
if not swift: print('NOT_RUN: Swift compiler unavailable'); sys.exit(77)
root=Path(os.environ.get('PRODUCT_ROOT',str(Path(__file__).resolve().parents[3])))
with tempfile.TemporaryDirectory() as td:
 td=Path(td);main=td/'main.swift';main.write_text(cfg['test_source']);exe=td/'test'
 c=subprocess.run([swift]+[str(root/p) for p in cfg['compile_inputs']]+[str(main),'-o',str(exe)],capture_output=True,text=True,timeout=90)
 print('compile_exit='+str(c.returncode));print(c.stdout+c.stderr)
 if c.returncode:sys.exit(2)
 c=subprocess.run([str(exe)],capture_output=True,text=True,timeout=15);print('semantic_exit='+str(c.returncode));print(c.stdout+c.stderr);sys.exit(c.returncode)

```

```json id=fixtures2
{
  "compile_inputs": [
    "Sources/GorAVSubtitles/ASSParser.swift",
    "Sources/GorAVSubtitles/SRTParser.swift",
    "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
    "Sources/GorAVSubtitles/SubtitleController.swift",
    "Sources/GorAVSubtitles/SubtitleCue.swift",
    "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
    "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
    "Sources/GorAVSubtitles/SubtitlePlan.swift",
    "Sources/GorAVSubtitles/SubtitleSchedule.swift",
    "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
    "Sources/GorAVSubtitles/SubtitleTrack.swift",
    "Sources/GorAVSubtitles/VTTParser.swift"
  ],
  "test_source": "import Foundation\nTask { @MainActor in\n let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)\n try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)\n defer {try? FileManager.default.removeItem(at:root)}\n let a=root.appendingPathComponent(\"A.mp4\"),b=root.appendingPathComponent(\"B.mp4\"),sub=root.appendingPathComponent(\"A.srt\")\n try Data().write(to:a);try Data().write(to:b)\n try Data(\"1\\n00:00:00,000 --> 00:00:10,000\\ntext\\n\".utf8).write(to:sub)\n let session=SubtitleSidecarSession(session:1,emit:{_ in})\n guard session.replaceSource(path:a.path) == nil else {print(\"SETUP_FAIL A\");exit(2)}\n let oldOutcome=await session.loadExactPrimary()\n guard case .selected = oldOutcome else {print(\"SETUP_FAIL actual SRT selection\");exit(2)}\n let original=session.selectionReceipt(for:oldOutcome)\n guard original.isCurrent(sourcePath:session.sourcePath,generation:session.generation) else {print(\"SETUP_FAIL initial receipt\");exit(2)}\n guard session.replaceSource(path:b.path) == nil else {print(\"SETUP_FAIL B\");exit(2)}\n let reissued=session.selectionReceipt(for:oldOutcome)\n let staleAccepted=reissued.isCurrent(sourcePath:session.sourcePath,generation:session.generation)\n print(staleAccepted ? \"FAIL old A selection restamped as current B\" : \"PASS old A selection remains stale\")\n session.close()\n exit(staleAccepted ? 1:0)\n}\ndispatchMain()\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
FAIL old A selection restamped as current B


```

Session API lease activated 2026-11-18 03:47 Europe/Istanbul through main scope decision; expires after2h without verified progress. Single production file only. Return origin-bound receipt atomically with selection. Preserve legacy API. Sequence integration after the A02serializationfix and A03controllerfix rebase, dependencies read-only. Full producer/host migration not in scope; NONQUALIFIED until measured gates.
