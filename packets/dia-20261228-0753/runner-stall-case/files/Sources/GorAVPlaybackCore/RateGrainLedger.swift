import Foundation

/// Frame and media-time arithmetic for a rate-carrying audio leg. Pure: no clock reads, no audio
/// hardware, no policy about buffers. The Mac side implements the stretch; this is the oracle it is
/// measured against (docs/rate-sink-design.md, sections 4 to 6).
///
/// The output rate is the device rate, so the ratio is simple: input frames consumed per output
/// frame equals the rate. At 2.0 the leg eats two input frames for every frame it renders; at 0.5 it
/// eats one for every second frame.
public struct RateGrainPlan: Equatable, Sendable {
    public let inputSampleRate: Double
    public let grainFrames: Int
    public let overlapFrames: Int
    public let rate: Double

    /// nil when the arguments have no meaning: the sample rate must be finite and positive, the
    /// rate finite and positive, the grain at least two frames, the overlap at most half a grain.
    public init?(inputSampleRate: Double, rate: Double, grainSeconds: Double) {
        guard inputSampleRate.isFinite, inputSampleRate > 0,
              rate.isFinite, rate > 0,
              grainSeconds.isFinite, grainSeconds > 0 else { return nil }
        let grain = Int((grainSeconds * inputSampleRate).rounded())
        guard grain >= 2 else { return nil }
        self.inputSampleRate = inputSampleRate
        self.grainFrames = grain
        self.overlapFrames = grain / 2
        self.rate = rate
    }

    public var inputFramesPerOutputFrame: Double { rate }
    public var latencyFrames: Int { grainFrames }
    public var latencySeconds: Double { Double(grainFrames) / inputSampleRate }
    public var isStretched: Bool { rate != 1.0 }

    public func inputFrames(forOutputFrames n: Int) -> Int {
        guard n > 0 else { return 0 }
        return Int((Double(n) * rate).rounded())
    }

    public func consumedMediaSeconds(outputFrames n: Int) -> Double {
        Double(inputFrames(forOutputFrames: n)) / inputSampleRate
    }
}

/// Running frame and media-time ledger for one rate-carrying leg. A rate change is staged and takes
/// effect at the next grain boundary, never mid-grain: a stretch that changes ratio inside a grain
/// is where drift starts, and the frames already accounted must stay at the rate that produced them.
public struct RateGrainLedger: Sendable {
    public let inputSampleRate: Double
    public let grainFrames: Int
    public private(set) var rate: Double
    public private(set) var inputFramesConsumed: Int = 0
    public private(set) var outputFramesProduced: Int = 0
    public private(set) var pendingRate: Double?
    /// The exact (unrounded) input-frame total. `inputFramesConsumed` is this value rounded, so the
    /// rounding happens once over the whole run instead of once per grain.
    private var exactInputFrames: Double = 0

    public init(inputSampleRate: Double, rate: Double, grainFrames: Int) {
        self.inputSampleRate = inputSampleRate
        self.rate = (rate.isFinite && rate > 0) ? rate : 1.0
        self.grainFrames = grainFrames > 0 ? grainFrames : 1
    }

    public var inputFramesPerOutputFrame: Double { rate }
    public var consumedMediaSeconds: Double { Double(inputFramesConsumed) / inputSampleRate }
    public var latencyFrames: Int { grainFrames }
    public var isStretched: Bool { rate != 1.0 }

    @discardableResult
    public mutating func requestRate(_ newRate: Double) -> Bool {
        guard newRate.isFinite, newRate > 0 else { return false }
        pendingRate = (newRate == rate) ? nil : newRate
        return true
    }

    /// End of one grain. The grain ending here is accounted at the rate that produced it, and only
    /// then does a staged rate take over: a request that arrives between grains therefore applies
    /// from the grain after the next one, which costs at most one grain of delay (30 ms) and never
    /// misstates frames that were actually produced at the old rate.
    public mutating func endGrain(outputFrames: Int) {
        guard outputFrames > 0 else { return }
        // Round the RUNNING TOTAL, not each grain. A grain whose product is not a whole number of
        // frames (1323 frames at 1.5 is 1984.5) rounds the same way every grain when each grain is
        // rounded on its own, so the ledger drifts by half a frame per grain: +50 frames over 100
        // grains, +60000 frames (1.361 s of media time) over an hour. Carrying the exact total keeps
        // inputFramesConsumed equal to round(frames produced at each rate), which is what the ledger
        // claims to report.
        exactInputFrames += Double(outputFrames) * rate
        inputFramesConsumed = Int(exactInputFrames.rounded())
        outputFramesProduced += outputFrames
        if let staged = pendingRate {
            rate = staged
            pendingRate = nil
        }
    }

    /// The run line, printed every run so a wrong ratio shows in the log instead of in the ear.
    public var rateStateLine: String {
        let rateText = String(format: "%.6f", rate)
        let ratioText = String(format: "%.6f", inputFramesPerOutputFrame)
        let latencyText = String(format: "%.3f", Double(latencyFrames) / inputSampleRate)
        return "RATE_STATE rate=" + rateText
            + " in/out=" + ratioText
            + " latency=" + String(latencyFrames) + " frames (" + latencyText + " s)"
            + " stretched=" + (isStretched ? "yes" : "no")
            + " consumed=" + String(inputFramesConsumed)
            + " produced=" + String(outputFramesProduced)
    }
}
