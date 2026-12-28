// in2-3 family 2: PQ (SMPTE ST 2084) and HLG (ITU-R BT.2100) EOTF/OETF.
// Pure Float, Foundation only, no new imports.

import Foundation

public enum TransferFunctions {
    // MARK: PQ (ST 2084); linear Y normalized so 1.0 = 10000 nits.
    private static let pqM1: Float = 2610.0 / 16384.0   // 0.1593017578125
    private static let pqM2: Float = 2523.0 / 4096.0 * 128.0 // 78.84375
    private static let pqC1: Float = 3424.0 / 4096.0    // 0.8359375
    private static let pqC2: Float = 2413.0 / 4096.0 * 32.0  // 18.8515625
    private static let pqC3: Float = 2392.0 / 4096.0 * 32.0  // 18.6875

    /// PQ inverse EOTF (OETF): display nits -> code value in [0, 1].
    public static func pqEncode(nits: Float) -> Float {
        let y = min(max(nits, 0), 10000) / 10000
        let ym = pow(y, pqM1)
        return pow((pqC1 + pqC2 * ym) / (1 + pqC3 * ym), pqM2)
    }

    /// PQ EOTF: code value -> display nits in [0, 10000].
    public static func pqDecode(code v: Float) -> Float {
        let vm = pow(min(max(v, 0), 1), 1 / pqM2)
        let num = max(vm - pqC1, 0)
        let den = pqC2 - pqC3 * vm
        guard den > 0 else { return 0 }
        return 10000 * pow(num / den, 1 / pqM1)
    }

    // MARK: HLG (BT.2100), scene-linear E in [0, 1].
    private static let hlgA: Float = 0.17883277
    private static let hlgB: Float = 1 - 4 * 0.17883277      // 0.28466892
    private static let hlgC: Float = 0.55991073              // 0.5 - a*ln(4a)

    /// HLG OETF: scene-linear signal -> code value in [0, 1].
    public static func hlgOETF(_ e: Float) -> Float {
        if e <= 0 { return 0 }
        if e <= 1 / 12 { return sqrt(3 * e) }
        return hlgA * log(12 * e - hlgB) + hlgC
    }

    /// HLG inverse OETF: code value -> scene-linear signal.
    public static func hlgOETFInverse(_ ep: Float) -> Float {
        if ep <= 0 { return 0 }
        if ep <= 0.5 { return ep * ep / 3 }
        return (exp((ep - hlgC) / hlgA) + hlgB) / 12
    }
}
