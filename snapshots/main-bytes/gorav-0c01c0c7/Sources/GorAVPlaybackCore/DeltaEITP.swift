// in2-3 family 4: ICtCp (ITU-R BT.2100-2) and delta E ITP (ITU-R BT.2124).
// Matrices per the Dolby ICtCp whitepaper (professional.dolby.com,
// ictcp_dolbywhitepaper_v071.pdf): integer-form BT.2020 RGB -> LMS,
// ST 2084 non-linearity, then ITP; metric = 720 * sqrt(dI^2 + 0.25 dCt^2
// + 0.25 dCp^2). Pure Float, Foundation only, no new imports.

import Foundation

public enum DeltaEITP {
    public typealias ICtCp = (i: Float, ct: Float, cp: Float)

    /// Linear BT.2020 RGB (1.0 = 10000 nits) -> ICtCp.
    public static func rgb2020ToICtCp(r: Float, g: Float, b: Float) -> ICtCp {
        let l = (1688 * r + 2146 * g + 262 * b) / 4096
        let m = (683 * r + 2951 * g + 462 * b) / 4096
        let s = (99 * r + 309 * g + 3688 * b) / 4096
        // PQ is defined for non-negative input; clamp cone responses.
        let lp = TransferFunctions.pqEncode(nits: max(l, 0) * 10000)
        let mp = TransferFunctions.pqEncode(nits: max(m, 0) * 10000)
        let sp = TransferFunctions.pqEncode(nits: max(s, 0) * 10000)
        return (0.5 * lp + 0.5 * mp,
                (6610 * lp - 13613 * mp + 7003 * sp) / 4096,
                (17933 * lp - 17390 * mp - 543 * sp) / 4096)
    }

    /// delta E ITP (BT.2124): 720 * sqrt(dI^2 + 0.25 dCt^2 + 0.25 dCp^2);
    /// 1.0 is approximately one just-noticeable difference.
    public static func deltaE(_ a: ICtCp, _ b: ICtCp) -> Float {
        let di = a.i - b.i, dct = a.ct - b.ct, dcp = a.cp - b.cp
        return 720 * sqrt(di * di + 0.25 * dct * dct + 0.25 * dcp * dcp)
    }
}
