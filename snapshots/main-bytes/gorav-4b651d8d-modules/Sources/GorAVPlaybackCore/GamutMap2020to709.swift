// in2-3 family 3: BT.2020 -> BT.709 perceptual gamut map.
// Method: constant-L*, constant-hue chroma compression in CIELAB (D65),
// the ICC perceptual-intent shape: in-gamut colors are re-encoded exactly
// (XYZ preserved); out-of-gamut colors slide along constant hue toward the
// neutral axis until the BT.709 encoding fits [0, 1] (binary search).
// Pure Float, Foundation only, no new imports.

import Foundation

public enum GamutMap2020to709 {
    public typealias RGB = (r: Float, g: Float, b: Float)
    public typealias XYZ = (x: Float, y: Float, z: Float)
    public typealias Lab = (l: Float, a: Float, b: Float)

    // BT.2020 and BT.709 primaries (xy) with D65 white (BT.2020-2 / BT.709-6).
    private static let p2020: [(Float, Float)] = [(0.708, 0.292), (0.170, 0.797), (0.131, 0.046)]
    private static let p709: [(Float, Float)] = [(0.64, 0.33), (0.30, 0.60), (0.15, 0.06)]
    private static let d65: (Float, Float) = (0.3127, 0.3290)
    // CIELAB reference white D65 (standard constants).
    private static let wn: XYZ = (0.95047, 1.0, 1.08883)

    /// RGB->XYZ matrix built from primaries + white (S solved per primary).
    private static func matrix(primaries p: [(Float, Float)], white w: (Float, Float)) -> [[Float]] {
        var m = [[Float]](repeating: [Float](repeating: 0, count: 3), count: 3)
        for c in 0..<3 {
            let (x, y) = p[c]
            m[0][c] = x / y; m[1][c] = 1; m[2][c] = (1 - x - y) / y
        }
        let wx = w.0 / w.1, wy: Float = 1, wz = (1 - w.0 - w.1) / w.1
        // Solve M * s = white by Gaussian elimination with pivoting.
        var a = m; var b: [Float] = [wx, wy, wz]
        for i in 0..<3 {
            var p = i
            for r in i..<3 where abs(a[r][i]) > abs(a[p][i]) { p = r }
            a.swapAt(i, p); b.swapAt(i, p)
            for r in (i + 1)..<3 {
                let f = a[r][i] / a[i][i]
                for c in i..<3 { a[r][c] -= f * a[i][c] }
                b[r] -= f * b[i]
            }
        }
        var s = [Float](repeating: 0, count: 3)
        for i in (0..<3).reversed() {
            var t = b[i]
            for c in (i + 1)..<3 { t -= a[i][c] * s[c] }
            s[i] = t / a[i][i]
        }
        for c in 0..<3 { for r in 0..<3 { m[r][c] *= s[c] } }
        return m
    }

    private static func inverse3(_ m: [[Float]]) -> [[Float]] {
        let a = m[0][0], b = m[0][1], c = m[0][2]
        let d = m[1][0], e = m[1][1], f = m[1][2]
        let g = m[2][0], h = m[2][1], i = m[2][2]
        let A = e * i - f * h, B = -(d * i - f * g), C = d * h - e * g
        let det = a * A + b * B + c * C
        return [[A / det, -(b * i - c * h) / det, (b * f - c * e) / det],
                [B / det, (a * i - c * g) / det, -(a * f - c * d) / det],
                [C / det, -(a * h - b * g) / det, (a * e - b * d) / det]]
    }

    private static let m2020 = matrix(primaries: p2020, white: d65)
    private static let m709inv = inverse3(matrix(primaries: p709, white: d65))
    private static let m709 = matrix(primaries: p709, white: d65)

    private static func apply(_ m: [[Float]], _ v: (Float, Float, Float)) -> (Float, Float, Float) {
        (m[0][0] * v.0 + m[0][1] * v.1 + m[0][2] * v.2,
         m[1][0] * v.0 + m[1][1] * v.1 + m[1][2] * v.2,
         m[2][0] * v.0 + m[2][1] * v.1 + m[2][2] * v.2)
    }

    public static func rgb2020ToXyz(_ rgb: RGB) -> XYZ { let t = apply(m2020, (rgb.r, rgb.g, rgb.b)); return (t.0, t.1, t.2) }
    public static func xyzToRgb709(_ xyz: XYZ) -> RGB { let t = apply(m709inv, (xyz.x, xyz.y, xyz.z)); return (t.0, t.1, t.2) }
    public static func rgb709ToXyz(_ rgb: RGB) -> XYZ { let t = apply(m709, (rgb.r, rgb.g, rgb.b)); return (t.0, t.1, t.2) }

    // MARK: CIELAB (D65)
    private static func fLab(_ t: Float) -> Float {
        let d: Float = 6.0 / 29.0
        return t > d * d * d ? pow(t, 1.0 / 3.0) : t / (3 * d * d) + 4.0 / 29.0
    }
    private static func fLabInv(_ t: Float) -> Float {
        let d: Float = 6.0 / 29.0
        return t > d ? t * t * t : 3 * d * d * (t - 4.0 / 29.0)
    }
    public static func xyzToLab(_ xyz: XYZ) -> Lab {
        let fx = fLab(xyz.x / wn.x), fy = fLab(xyz.y / wn.y), fz = fLab(xyz.z / wn.z)
        return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))
    }
    public static func labToXyz(_ lab: Lab) -> XYZ {
        let fy = (lab.l + 16) / 116
        return (wn.x * fLabInv(fy + lab.a / 500), wn.y * fLabInv(fy), wn.z * fLabInv(fy - lab.b / 200))
    }

    /// In BT.709 gamut iff every channel of the 709 encoding fits [0, 1].
    public static func inGamut709(_ xyz: XYZ, tolerance: Float = 1e-5) -> Bool {
        let rgb = xyzToRgb709(xyz)
        return rgb.r >= -tolerance && rgb.r <= 1 + tolerance
            && rgb.g >= -tolerance && rgb.g <= 1 + tolerance
            && rgb.b >= -tolerance && rgb.b <= 1 + tolerance
    }

    /// Perceptual map BT.2020 RGB (linear) -> BT.709 RGB (linear).
    /// In-gamut: exact re-encode (XYZ preserved). Out-of-gamut: constant
    /// L* and hue, chroma compressed by binary search onto the gamut shell.
    public static func perceptualMap(_ rgb: RGB) -> RGB {
        let xyz = rgb2020ToXyz(rgb)
        func clamped(_ t: RGB) -> RGB { (min(max(t.r, 0), 1), min(max(t.g, 0), 1), min(max(t.b, 0), 1)) }
        if inGamut709(xyz) { return clamped(xyzToRgb709(xyz)) }
        let lab = xyzToLab(xyz)
        let chroma = sqrt(lab.a * lab.a + lab.b * lab.b)
        guard chroma > 0 else { return clamped(xyzToRgb709(xyz)) }
        let hue = atan2(lab.b, lab.a)
        var lo: Float = 0, hi = chroma
        for _ in 0..<40 {
            let mid = 0.5 * (lo + hi)
            let cand = labToXyz((lab.l, mid * cos(hue), mid * sin(hue)))
            if inGamut709(cand) { lo = mid } else { hi = mid }
        }
        return clamped(xyzToRgb709(labToXyz((lab.l, lo * cos(hue), lo * sin(hue)))))
    }
}
