// HandDepthStyle.swift
// Pure geometry: per-bone width/alpha from joint depth, and a palm polygon,
// for the camera hand wireframe. Foundation only, no product types.
// Packet: in2-8 (dia-20261207-1415). Lab: in2.
import Foundation

/// One hand joint: picture-unit x/y, optional depth z, detector confidence.
struct HandPoint: Equatable {
    let x: Double
    let y: Double
    let z: Double?
    let confidence: Double
}

struct HandDepthStyle {
    /// Style of one bone (a pair of adjacent joints in a chain run).
    struct BoneStyle: Equatable {
        let width: Double
        let alpha: Double
    }

    /// A styled bone: the two joint indices (HandJoint order) and its style.
    struct Bone: Equatable {
        let from: Int
        let to: Int
        let style: BoneStyle
    }

    /// The 21-joint order of HandJoint in Wireframe.swift (Vision order):
    /// wrist, thumb (CMC, MP, IP, tip), index/middle/ring/little (MCP, PIP, DIP, tip).
    static let jointOrder: [String] = [
        "wrist",
        "thumbCMC", "thumbMP", "thumbIP", "thumbTip",
        "indexMCP", "indexPIP", "indexDIP", "indexTip",
        "middleMCP", "middlePIP", "middleDIP", "middleTip",
        "ringMCP", "ringPIP", "ringDIP", "ringTip",
        "littleMCP", "littlePIP", "littleDIP", "littleTip",
    ]

    /// Bone chains as joint-index runs, mirroring WireGeometry.handChains.
    /// A run breaks where a joint is missing (below confidence), like today.
    static let chains: [[Int]] = [
        [0, 1, 2, 3, 4],        // wrist..thumbTip
        [5, 6, 7, 8],           // index
        [9, 10, 11, 12],        // middle
        [13, 14, 15, 16],       // ring
        [17, 18, 19, 20],       // little
        [0, 1, 5, 9, 13, 17, 0] // palm outline, closes at the wrist
    ]

    /// Palm polygon: the palm outline joints, closed implicitly (last index
    /// connects back to the first; no repeated index).
    static let palmOutline: [Int] = [0, 1, 5, 9, 13, 17]

    /// Today's flat style (Wireframe.swift: lineWidth = 2*dotRadius/dotToLine
    /// = 2*0.0025/4.0 of the picture width; bones are fully opaque).
    /// z-less input reproduces this exactly.
    static let flatWidth: Double = 0.00125
    static let flatAlpha: Double = 1.0

    /// A joint below this confidence is missing (Wireframe.swift handPointConfidence).
    static let confidenceThreshold: Double = 0.3

    // PROPOSALS: depth range and style bounds. z is depth (larger = farther);
    // joints outside [zNear, zFar] clamp to the bounds, so extreme z stays bounded.
    let zNear: Double      // PROPOSAL: z at which bones are widest/most opaque
    let zFar: Double       // PROPOSAL: z at which bones are thinnest/most transparent
    let nearWidth: Double  // PROPOSAL: 2.5x the flat width
    let farWidth: Double   // PROPOSAL: 0.5x the flat width
    let nearAlpha: Double  // PROPOSAL
    let farAlpha: Double   // PROPOSAL

    init(zNear: Double = 0.0, zFar: Double = 1.0,
         nearWidth: Double = 0.003125, farWidth: Double = 0.000625,
         nearAlpha: Double = 1.0, farAlpha: Double = 0.4) {
        self.zNear = zNear
        self.zFar = zFar
        self.nearWidth = nearWidth
        self.farWidth = farWidth
        self.nearAlpha = nearAlpha
        self.farAlpha = farAlpha
    }

    /// Style for one bone from the mean z of its two joints.
    /// z missing on either joint -> today's flat style exactly.
    /// Nearer (smaller z) = wider and more opaque; clamped, monotonic in z.
    func style(meanZ z: Double?) -> BoneStyle {
        guard let z = z, z.isFinite else {
            return BoneStyle(width: Self.flatWidth, alpha: Self.flatAlpha)
        }
        let span = zFar - zNear
        let t = span > 0 ? min(1, max(0, (z - zNear) / span)) : 0
        // Exact bounds at and past the extremes: no rounding past the clamp.
        if t <= 0 { return BoneStyle(width: nearWidth, alpha: nearAlpha) }
        if t >= 1 { return BoneStyle(width: farWidth, alpha: farAlpha) }
        return BoneStyle(width: nearWidth + t * (farWidth - nearWidth),
                         alpha: nearAlpha + t * (farAlpha - nearAlpha))
    }

    /// True when the joint is present (index valid, confidence at threshold).
    static func present(_ joints: [HandPoint], _ index: Int) -> Bool {
        joints.indices.contains(index) && joints[index].confidence >= confidenceThreshold
    }

    /// Styled bones for one frame. Chain runs break at missing joints exactly
    /// like WireGeometry.hand does today; each bone's style comes from the
    /// mean z of its two joints (z-less input = flat style on every bone).
    func bones(joints: [HandPoint]) -> [Bone] {
        var result: [Bone] = []
        for chain in Self.chains {
            var run: [Int] = []
            func flush() {
                if run.count > 1 {
                    for i in 0..<(run.count - 1) { result.append(bone(run[i], run[i + 1], joints)) }
                }
                run = []
            }
            for index in chain {
                if Self.present(joints, index) { run.append(index) } else { flush() }
            }
            flush()
        }
        return result
    }

    private func bone(_ a: Int, _ b: Int, _ joints: [HandPoint]) -> Bone {
        let za = joints[a].z, zb = joints[b].z
        let mean: Double? = (za != nil && zb != nil) ? (za! + zb!) / 2 : nil
        return Bone(from: a, to: b, style: style(meanZ: mean))
    }

    /// Palm polygon as an index list over the palm outline joints: no repeated
    /// index, closed (last connects to first), with a consistent winding.
    /// Winding is made counterclockwise in the input coordinate space
    /// (positive signed area); a clockwise outline is reversed.
    /// Returns nil when any palm joint is missing (like a broken chain today).
    func palmPolygon(joints: [HandPoint]) -> [Int]? {
        for index in Self.palmOutline where !Self.present(joints, index) { return nil }
        var area = 0.0
        let outline = Self.palmOutline
        for i in 0..<outline.count {
            let p = joints[outline[i]], q = joints[outline[(i + 1) % outline.count]]
            area += p.x * q.y - q.x * p.y
        }
        return area >= 0 ? outline : outline.reversed()
    }
}
