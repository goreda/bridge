import Foundation

// R8 (arch-195l, dispatch L6): crop detection consuming the P27 frame tap.
// Reading recorded per dispatch: this is the letterbox/pillarbox analysis the
// CropDetecting seam reserved, fed by tapped frames (P27), so the engine's
// crop path reads decoded frames directly and no longer needs photon's
// screenshot reads (PLAN.md P27: "today these read mpv output or
// screenshots"). Pixel analysis here is pure value-type Swift over a luma
// plane: Linux-verifiable, no CoreVideo import; the Darwin CVPixelBuffer
// adapter lives in GorAVMacShell/TappedFrameLuma.swift.

/// Downsample-free view of one frame's luma. `strideBytes` may exceed `width`
/// (padded planes); bytes outside the width are never read.
public struct LumaPlane: Equatable, Sendable {
    public let bytes: [UInt8]
    public let width: Int
    public let height: Int
    public let strideBytes: Int
    public init?(bytes: [UInt8], width: Int, height: Int, strideBytes: Int) {
        guard width > 0, height > 0, strideBytes >= width else { return nil }
        let (lastRow, overflow) = strideBytes.multipliedReportingOverflow(by: height - 1)
        let (needed, overflow2) = lastRow.addingReportingOverflow(width)
        guard !overflow, !overflow2, bytes.count >= needed else { return nil }
        self.bytes = bytes; self.width = width; self.height = height
        self.strideBytes = strideBytes
    }
}

public struct BorderScanConfig: Equatable, Sendable {
    /// Inclusive mean-luma ceiling for a row/column to count as a black bar.
    public var barMaxLuma: Int = 16
    /// No sampled pixel inside a bar row/column may exceed this (letterbox
    /// bars with noise/logo residue stay bars; bright content does not).
    public var barMaxPeak: Int = 48
    /// Bars thinner than this are ignored (1px edge noise is not a bar).
    public var minBarPx: Int = 2
    /// Per-dimension cap: bar share beyond this means dark content, not bars.
    public var maxBarFraction: Double = 0.45
    /// The remaining inner region must keep at least this share per dimension.
    public var minRemainFraction: Double = 0.20
    /// Pixel sampling step inside one row/column scan. >= 1.
    public var sampleStride: Int = 8
    public init(barMaxLuma: Int = 16, barMaxPeak: Int = 48, minBarPx: Int = 2,
                maxBarFraction: Double = 0.45, minRemainFraction: Double = 0.20,
                sampleStride: Int = 8) {
        self.barMaxLuma = barMaxLuma; self.barMaxPeak = barMaxPeak
        self.minBarPx = minBarPx; self.maxBarFraction = maxBarFraction
        self.minRemainFraction = minRemainFraction; self.sampleStride = sampleStride
    }
    public var isValid: Bool {
        (0...255).contains(barMaxLuma) && (0...255).contains(barMaxPeak)
            && barMaxLuma <= barMaxPeak && minBarPx >= 1 && sampleStride >= 1
            && maxBarFraction.isFinite && maxBarFraction > 0 && maxBarFraction < 0.5
            && minRemainFraction.isFinite && minRemainFraction > 0 && minRemainFraction <= 1
    }
}

public enum TapCropDetector {
    /// Mean/peak of one row or column sampled every `step` pixels. Integer
    /// only; the caller guarantees the range is inside the plane.
    private static func scan(_ p: LumaPlane, horizontal: Bool, index: Int, step: Int)
        -> (mean: Int, peak: Int) {
        var sum = 0, peak = 0, n = 0
        if horizontal {
            let base = index * p.strideBytes
            var x = 0
            while x < p.width {
                let v = Int(p.bytes[base + x])
                sum += v; if v > peak { peak = v }; n += 1
                x += step
            }
        } else {
            var y = 0
            while y < p.height {
                let v = Int(p.bytes[y * p.strideBytes + index])
                sum += v; if v > peak { peak = v }; n += 1
                y += step
            }
        }
        return (n > 0 ? sum / n : 0, peak)
    }

    /// Detect letterbox/pillarbox bars. nil = no crop suggestion (no bars,
    /// dark frame, or a degenerate/over-aggressive result). Deterministic:
    /// same plane and config always give the same answer.
    /// One named reason this frame yields no suggestion, in the order the detector has
    /// always applied the rules. `nil` from `detect` means exactly one of these, and the
    /// poller that treats every `nil` as "no bars" can now ask which.
    public enum CropDetectionRefusal: Equatable, Sendable, CustomStringConvertible {
        case invalidConfig
        case noBars
        case barShareTooLarge(topBottom: Bool)
        case degenerateInner(width: Int, height: Int)
        case innerTooSmall(width: Int, height: Int)
        case darkFrame(meanLuma: Int)
        case unrepresentableRect
        public var description: String {
            switch self {
            case .invalidConfig: return "the border scan config is invalid"
            case .noBars: return "no bar row or column met the thresholds"
            case .barShareTooLarge(let topBottom):
                return topBottom ? "the top and bottom bars cover too much of the frame"
                                : "the left and right bars cover too much of the frame"
            case .degenerateInner(let w, let h): return "the inner region \(w)x\(h) is degenerate"
            case .innerTooSmall(let w, let h): return "the inner region \(w)x\(h) is below the remain share"
            case .darkFrame(let mean): return "the inner region is bar-dark (mean \(mean))"
            case .unrepresentableRect: return "the inner region is not a representable rect"
            }
        }
    }

    struct Analysis {
        let top: Int, bottom: Int, left: Int, right: Int
        let innerW: Int, innerH: Int
        let refusal: CropDetectionRefusal?
    }

    /// The whole detector, once: the bar scan, every guard in its own order, and the
    /// reason if any guard refused. `detect` and `refusal` both read this, so the
    /// suggestion and the named reason cannot disagree.
    static func analyze(_ p: LumaPlane, config: BorderScanConfig) -> Analysis {
        // The config guard comes first, exactly as the detector had it: an invalid config
        // may carry a stride below 1, and the scan must not run on it.
        if !config.isValid {
            return Analysis(top: 0, bottom: 0, left: 0, right: 0,
                            innerW: p.width, innerH: p.height, refusal: .invalidConfig)
        }
        let step = config.sampleStride
        func isBarRow(_ y: Int) -> Bool {
            let s = scan(p, horizontal: true, index: y, step: step)
            return s.mean <= config.barMaxLuma && s.peak <= config.barMaxPeak
        }
        func isBarColumn(_ x: Int) -> Bool {
            let s = scan(p, horizontal: false, index: x, step: step)
            return s.mean <= config.barMaxLuma && s.peak <= config.barMaxPeak
        }
        var top = 0
        while top < p.height, isBarRow(top) { top += 1 }
        var bottom = 0
        while bottom < p.height - top, isBarRow(p.height - 1 - bottom) { bottom += 1 }
        var left = 0
        while left < p.width, isBarColumn(left) { left += 1 }
        var right = 0
        while right < p.width - left, isBarColumn(p.width - 1 - right) { right += 1 }
        if top < config.minBarPx { top = 0 }
        if bottom < config.minBarPx { bottom = 0 }
        if left < config.minBarPx { left = 0 }
        if right < config.minBarPx { right = 0 }
        let innerW = p.width - left - right, innerH = p.height - top - bottom
        func made(_ r: CropDetectionRefusal) -> Analysis {
            Analysis(top: top, bottom: bottom, left: left, right: right,
                     innerW: innerW, innerH: innerH, refusal: r)
        }
        if top + bottom + left + right <= 0 { return made(.noBars) }
        if Double(top + bottom) > config.maxBarFraction * Double(p.height) {
            return made(.barShareTooLarge(topBottom: true))
        }
        if Double(left + right) > config.maxBarFraction * Double(p.width) {
            return made(.barShareTooLarge(topBottom: false))
        }
        if innerW < 1 || innerH < 1 { return made(.degenerateInner(width: innerW, height: innerH)) }
        if Double(innerW) < config.minRemainFraction * Double(p.width) {
            return made(.innerTooSmall(width: innerW, height: innerH))
        }
        if Double(innerH) < config.minRemainFraction * Double(p.height) {
            return made(.innerTooSmall(width: innerW, height: innerH))
        }
        var sum = 0, n = 0
        var y = top
        while y < top + innerH {
            let s = scan(p, horizontal: true, index: y, step: step)
            sum += s.mean; n += 1
            y += max(1, innerH / 16)
        }
        if n > 0, sum / n <= config.barMaxLuma { return made(.darkFrame(meanLuma: sum / n)) }
        guard NormalizedRect(x: Double(left) / Double(p.width),
                             y: Double(top) / Double(p.height),
                             w: Double(innerW) / Double(p.width),
                             h: Double(innerH) / Double(p.height)) != nil else {
            return made(.unrepresentableRect)
        }
        return Analysis(top: top, bottom: bottom, left: left, right: right,
                        innerW: innerW, innerH: innerH, refusal: nil)
    }

    /// Every reason this frame yields no suggestion, or `nil` when it yields one.
    public static func refusal(_ p: LumaPlane, config: BorderScanConfig = BorderScanConfig())
        -> CropDetectionRefusal? {
        analyze(p, config: config).refusal
    }

    public static func detect(_ p: LumaPlane, config: BorderScanConfig = BorderScanConfig())
        -> CropSuggestion? {
        suggestion(analyze(p, config: config), p, config: config)
    }

    /// The suggestion for an analysis that refused nothing, or nil. Split out so the pump
    /// can analyse a frame once and still get both the reason and the suggestion.
    static func suggestion(_ a: Analysis, _ p: LumaPlane, config: BorderScanConfig)
        -> CropSuggestion? {
        guard a.refusal == nil else { return nil }
        let step = config.sampleStride
        guard let rect = NormalizedRect(x: Double(a.left) / Double(p.width),
                                        y: Double(a.top) / Double(p.height),
                                        w: Double(a.innerW) / Double(p.width),
                                        h: Double(a.innerH) / Double(p.height)) else { return nil }
        // Confidence from bar cleanliness: cleaner bars (lower peak) score
        // higher, floored so a noisy-but-real bar still crosses a 0.5 gate.
        var worstPeak = 0
        if a.top > 0 { worstPeak = max(worstPeak, scan(p, horizontal: true, index: a.top - 1, step: step).peak) }
        if a.left > 0 { worstPeak = max(worstPeak, scan(p, horizontal: false, index: a.left - 1, step: step).peak) }
        let confidence = min(1.0, max(0.5, 1.0 - Double(worstPeak) / 510.0))
        return CropSuggestion(rect: rect, confidence: confidence)
    }
}

/// Rate-limited, hysteresis-filtered pump from tapped frames to crop
/// suggestions. A suggestion is emitted only after `requiredAgreement`
/// consecutive agreeing detections; bars that vanish for `requiredAgreement`
/// consecutive frames emit a `.full` suggestion (auto-clear). No-bar frames
/// never clear sooner than that: one bright full-frame scene must not undo a
/// stable crop. Every suppression is counter-visible; nothing is silent.
public struct CropDetectionPump: Sendable {
    public struct Counters: Equatable, Sendable {
        public var polls = 0
        public var framesSeen = 0
        public var detections = 0
        public var emitted = 0
        public var emittedClears = 0
        public var suppressedRate = 0
        public var suppressedUnstable = 0
        /// Frames the detector could evaluate and refused for a reason other than "no bars".
        /// They are evidence of nothing, so they neither detect nor clear.
        public var abstained = 0
        public init() {}
    }
    public private(set) var counters = Counters()
    public let minInterval: Double
    public let requiredAgreement: Int
    /// Per-component normalized tolerance for "same rect as last time".
    public let tolerance: Double
    private var lastPollClock: Double?
    private var pending: CropSuggestion?
    private var pendingCount = 0
    private var clearCount = 0
    /// Last emitted suggestion; nil until the first stable detection.
    public private(set) var lastEmitted: CropSuggestion?

    public init?(minInterval: Double = 1.0, requiredAgreement: Int = 3, tolerance: Double = 0.01) {
        guard minInterval.isFinite, minInterval >= 0, requiredAgreement >= 1,
              tolerance.isFinite, tolerance > 0, tolerance < 1 else { return nil }
        self.minInterval = minInterval
        self.requiredAgreement = requiredAgreement
        self.tolerance = tolerance
    }

    private func agrees(_ a: NormalizedRect, _ b: NormalizedRect) -> Bool {
        abs(a.x - b.x) <= tolerance && abs(a.y - b.y) <= tolerance
            && abs(a.w - b.w) <= tolerance && abs(a.h - b.h) <= tolerance
    }

    /// One poll tick. `clock` is seconds (any monotonic source). `plane` nil
    /// means the tap had no frame this tick: counted as a poll but neither a
    /// detection nor a clear vote, and it does not disturb pending stability.
    @discardableResult
    public mutating func poll(clock: Double, plane: LumaPlane?,
                              config: BorderScanConfig = BorderScanConfig()) -> CropSuggestion? {
        counters.polls += 1
        guard clock.isFinite else { counters.suppressedRate += 1; return nil }
        if let last = lastPollClock, clock - last < minInterval {
            counters.suppressedRate += 1
            return nil
        }
        lastPollClock = clock
        guard let plane else { return nil }
        counters.framesSeen += 1
        let analysis = TapCropDetector.analyze(plane, config: config)
        if let refusal = analysis.refusal, refusal != .noBars {
            // An evaluated frame refused for any other reason is evidence of nothing: it
            // abstains. Not a clear vote, and it does not disturb the pending run, exactly
            // as a missing frame does not. Uncertainty is not a full frame; the pump keeps
            // the crop it already emitted.
            counters.abstained += 1
            return nil
        }
        guard let suggestion = TapCropDetector.suggestion(analysis, plane, config: config) else {
            // No bars on this frame: one clear vote. Pending detection is
            // dropped; clearing needs its own agreement run.
            pending = nil; pendingCount = 0
            clearCount += 1
            if clearCount >= requiredAgreement,
               let last = lastEmitted, !agrees(last.rect, .full) {
                let clear = CropSuggestion(rect: .full, confidence: 0.6)!
                lastEmitted = clear
                clearCount = 0
                counters.emitted += 1
                counters.emittedClears += 1
                return clear
            }
            if clearCount >= requiredAgreement { clearCount = 0 }
            counters.suppressedUnstable += 1
            return nil
        }
        counters.detections += 1
        clearCount = 0
        if let p = pending, agrees(p.rect, suggestion.rect) {
            pendingCount += 1
        } else {
            pending = suggestion
            pendingCount = 1
        }
        guard pendingCount >= requiredAgreement else {
            counters.suppressedUnstable += 1
            return nil
        }
        if let last = lastEmitted, agrees(last.rect, suggestion.rect) { return nil }
        lastEmitted = suggestion
        counters.emitted += 1
        return suggestion
    }
}
