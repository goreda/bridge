import Foundation
public enum AudioMediaTime {
    private static func gcd(_ x: Int64, _ y: Int64) -> Int64 {
        var a = x, b = y
        while b != 0 { let r = a % b; a = b; b = r }
        return a
    }
    public static func add(_ a: RationalTime, _ b: RationalTime) throws -> RationalTime {
        let g = gcd(Int64(a.timescale), Int64(b.timescale))
        let am = Int64(b.timescale) / g, bm = Int64(a.timescale) / g
        let (den, od) = Int64(a.timescale).multipliedReportingOverflow(by: am)
        let (av, oa) = a.value.multipliedReportingOverflow(by: am)
        let (bv, ob) = b.value.multipliedReportingOverflow(by: bm)
        let (sum, os) = av.addingReportingOverflow(bv)
        guard !od, !oa, !ob, !os, den <= Int64(Int32.max) else { throw SeekTimeError.overflow }
        return try RationalTime(value: sum, timescale: Int32(den)).normalized
    }
    public static func subtract(_ a: RationalTime, _ b: RationalTime) throws -> RationalTime {
        guard b.value != Int64.min else { throw SeekTimeError.overflow }
        return try add(a, RationalTime(value: -b.value, timescale: b.timescale))
    }
    public static func timestamp(_ pts: Int64, timebase: RationalTime) throws -> RationalTime {
        let (v, overflow) = pts.multipliedReportingOverflow(by: timebase.value)
        guard !overflow else { throw SeekTimeError.overflow }
        return try RationalTime(value: v, timescale: timebase.timescale).normalized
    }
    /// Converted-audio input continuity tolerance for one stream: the COARSER
    /// of one container-timebase tick and one audio sample period. A 90 kHz
    /// (mpegts) container tick (11.1 us) is finer than one sample at 44.1 kHz
    /// (22.7 us); measured live (2026-11-16 mux segment leg): the container PTS
    /// ladder is not sample-aligned and per-frame offsets from a sample-exact
    /// cursor oscillate within +/-0.61 samples without accumulating, so a
    /// one-container-tick gate kills continuous audio. Sub-sample differences
    /// cannot be gap-filled (silence fill works in whole samples) and signal
    /// no missing audio. The Matroska case below keeps its 1 ms container tick,
    /// which is coarser than one sample.
    public static func continuityTick(containerTimebase: RationalTime, audioRate: Int32) throws -> RationalTime {
        guard audioRate > 0 else { throw SeekTimeError.invalidTimescale }
        let sampleTick = try RationalTime(value: 1, timescale: audioRate)
        return containerTimebase < sampleTick ? sampleTick : containerTimebase
    }

    public static func trimSamples(target: RationalTime, frameStart: RationalTime, rate: Int32) throws -> Int64 {
        guard rate > 0 else { throw SeekTimeError.invalidTimescale }
        let delta = try subtract(target, frameStart)
        if delta.value <= 0 { return 0 }
        let floor = try delta.floorTicks(toTimescale: rate)
        let exact = try RationalTime(value: floor, timescale: rate)
        if exact == delta { return floor }
        let (ceil, overflow) = floor.addingReportingOverflow(1)
        guard !overflow else { throw SeekTimeError.overflow }
        return ceil
    }
}
