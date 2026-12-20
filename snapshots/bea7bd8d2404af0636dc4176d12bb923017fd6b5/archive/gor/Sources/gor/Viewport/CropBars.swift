import Foundation

/// The black-bar decision, with no graphics framework in sight.
///
/// Everything here works on a raster already in memory: bytes, geometry, plain
/// arithmetic. The CoreGraphics path that produces those bytes stays in CropDetector.
/// Keeping the rule out of that file is what lets a host feed it a synthetic raster
/// and run this exact code on any machine with a Swift toolchain.
enum CropBars {
    static let analysisMaxWidth = 960
    // Auto-only: black-dominated frames cannot establish picture boundaries.
    // This is deliberately above ordinary letter/pillarbox area, not a claim
    // that all film formats have bars smaller than a fixed quarter-frame.
    static let autoBlackDominanceFraction = 0.55
    static let autoNearBlackLuminance = 12.0
    // A bar is flat; a picture row is not. A band whose rows vary more than this is
    // content that the adaptive threshold happened to classify as black, and cutting
    // it is exactly the cut the rule forbids.
    //
    // The value is a measured margin, not a round number: a real letterbox whose bar
    // carries 1 luma of noise survives at 1.0 and is rejected at 0.5, one carrying
    // 2 luma survives at 2.0. This sits a factor of two above the highest passing
    // case. Its own red case: a dark band that varies 6..16 luma is rejected here and
    // comes back as a crop if this is raised to 8.0.
    static let barMaxSpread = 4.0

    static func analyze(bytes: [UInt8], width: Int, height: Int, bytesPerRow: Int, bytesPerPixel: Int,
                            sampleWidth: Int, originalWidth: Int, safeSymmetric: Bool, auto: Bool)
        -> (crop: CGRect?, centerLum: Double, eligible: Bool, signature: [UInt8]) {

        func rowLuminance(_ y: Int) -> Double {
            let rowStart = y * bytesPerRow
            var total: Double = 0
            for x in 0..<width {
                let r = Double(bytes[rowStart + x * bytesPerPixel])
                let g = Double(bytes[rowStart + x * bytesPerPixel + 1])
                let b = Double(bytes[rowStart + x * bytesPerPixel + 2])
                total += r * 0.299 + g * 0.587 + b * 0.114
            }
            return total / Double(width)
        }

        func columnLuminance(_ x: Int) -> Double {
            var total: Double = 0
            for y in 0..<height {
                let idx = y * bytesPerRow + x * bytesPerPixel
                let r   = Double(bytes[idx])
                let g   = Double(bytes[idx + 1])
                let b   = Double(bytes[idx + 2])
                total  += r * 0.299 + g * 0.587 + b * 0.114
            }
            return total / Double(height)
        }

        // One raster pass for black occupancy and a coarse frame signature.
        // The signature uses cell means, so JPEG noise and tiny line motion
        // cannot turn one static title card into independent votes.
        let cellsX = 8, cellsY = 8
        var cellTotals = [Int](repeating: 0, count: cellsX * cellsY)
        var cellCounts = [Int](repeating: 0, count: cellsX * cellsY)
        var nearBlack = 0
        if auto {
            for y in 0..<height {
                for x in 0..<width {
                    let idx = y * bytesPerRow + x * bytesPerPixel
                    let l = (Int(bytes[idx]) * 77 + Int(bytes[idx + 1]) * 150
                        + Int(bytes[idx + 2]) * 29) / 256
                    if l <= Int(Self.autoNearBlackLuminance) { nearBlack += 1 }
                    let cell = min(cellsY - 1, y * cellsY / height) * cellsX
                        + min(cellsX - 1, x * cellsX / width)
                    cellTotals[cell] += l
                    cellCounts[cell] += 1
                }
            }
        }
        let signature: [UInt8] = auto ? cellTotals.indices.map { i in
            UInt8(min(255, cellTotals[i] / max(1, cellCounts[i]) / 8))
        } : []
        let blackFraction = auto ? Double(nearBlack) / Double(width * height) : 0
        let eligible = !auto || blackFraction < Self.autoBlackDominanceFraction
        if !eligible {
            print("[cropdetect] auto frame skipped: black-dominated (nearBlack=\(String(format: "%.2f", blackFraction)))")
            return (nil, 0, false, signature)
        }

        let centerYStart = height * 2 / 10
        let centerYEnd   = height * 8 / 10
        var centerLumSum: Double = 0
        var centerCount          = 0
        for y in centerYStart..<centerYEnd {
            centerLumSum += rowLuminance(y)
            centerCount  += 1
        }
        let centerLum = centerLumSum / Double(centerCount)

        guard centerLum >= 15.0 else {
            print("[cropdetect] dark scene (centerLum=\(Int(centerLum))), frame skipped")
            return (nil, centerLum, eligible, signature)
        }

        // The bar threshold may never sit above the near-black line. Two thresholds that
        // disagree are the whole defect: a content row at luma 16 is content to
        // autoNearBlackLuminance (12) and was a bar to the old ceiling (20), so a dark film
        // with a bright logo in the middle had its own picture rows removed.
        let blackThreshold = min(Self.autoNearBlackLuminance, max(8.0, centerLum * 0.20))

        var topBlackRows = 0
        var topHitScanCeiling = false
        for y in 0..<height/3 {
            if rowLuminance(y) < blackThreshold {
                topBlackRows += 1
                if y == height/3 - 1 { topHitScanCeiling = true }
            } else { break }
        }

        var bottomBlackRows = 0
        var bottomHitScanCeiling = false
        for y in stride(from: height-1, through: height-height/3, by: -1) {
            if rowLuminance(y) < blackThreshold {
                bottomBlackRows += 1
                if y == height-height/3 { bottomHitScanCeiling = true }
            } else { break }
        }

        var leftBlackCols = 0
        for x in 0..<width/3 {
            if columnLuminance(x) < blackThreshold { leftBlackCols += 1 } else { break }
        }

        var rightBlackCols = 0
        for x in stride(from: width-1, through: width-width/3, by: -1) {
            if columnLuminance(x) < blackThreshold { rightBlackCols += 1 } else { break }
        }

        // A bar is flat. Measure each band that is about to be removed and pull it back
        // when it is not: a rect that removes picture is the failure this detector exists
        // to avoid, and "when in doubt, do not cut" is the rule it implements.
        func bandSpread(_ count: Int, _ value: (Int) -> Double) -> Double {
            guard count > 0 else { return 0 }
            var lo = Double.greatestFiniteMagnitude
            var hi = -Double.greatestFiniteMagnitude
            for i in 0..<count {
                let v = value(i)
                lo = min(lo, v)
                hi = max(hi, v)
            }
            return hi - lo
        }
        if topBlackRows > 0, bandSpread(topBlackRows, { rowLuminance($0) }) > Self.barMaxSpread {
            print("[cropdetect] top band is not flat (spread > \(Self.barMaxSpread)) - not cut")
            topBlackRows = 0
        }
        if bottomBlackRows > 0, bandSpread(bottomBlackRows, { rowLuminance(height - 1 - $0) }) > Self.barMaxSpread {
            print("[cropdetect] bottom band is not flat (spread > \(Self.barMaxSpread)) - not cut")
            bottomBlackRows = 0
        }
        if leftBlackCols > 0, bandSpread(leftBlackCols, { columnLuminance($0) }) > Self.barMaxSpread {
            print("[cropdetect] left band is not flat (spread > \(Self.barMaxSpread)) - not cut")
            leftBlackCols = 0
        }
        if rightBlackCols > 0, bandSpread(rightBlackCols, { columnLuminance(width - 1 - $0) }) > Self.barMaxSpread {
            print("[cropdetect] right band is not flat (spread > \(Self.barMaxSpread)) - not cut")
            rightBlackCols = 0
        }

        let minPx: CGFloat = max(2, 6 * CGFloat(sampleWidth) / CGFloat(originalWidth))

        // Only a pair of bands can support a symmetric crop. One-sided
        // black space must not remove picture from the opposite edge.
        let topBottomRatio = topBlackRows == 0 && bottomBlackRows == 0 ? 1.0
            : Double(min(topBlackRows, bottomBlackRows)) / Double(max(topBlackRows, bottomBlackRows))
        let leftRightRatio = leftBlackCols == 0 && rightBlackCols == 0 ? 1.0
            : Double(min(leftBlackCols, rightBlackCols)) / Double(max(leftBlackCols, rightBlackCols))

        let verticalScanUnreliable = (topHitScanCeiling || bottomHitScanCeiling)
            && leftBlackCols < width/3 && rightBlackCols < width/3

        let hasVerticalBand   = (topBlackRows > Int(minPx) || bottomBlackRows > Int(minPx)) && topBottomRatio > 0.5 && !verticalScanUnreliable
        let hasHorizontalBand = (leftBlackCols > Int(minPx) || rightBlackCols > Int(minPx)) && leftRightRatio > 0.5

        if verticalScanUnreliable {
            print("[cropdetect] top/bottom scan hit height/3 ceiling (no real edge found), treated as dark scene overall — vertical band rejected")
        }
        print("[cropdetect] top=\(topBlackRows) bottom=\(bottomBlackRows) left=\(leftBlackCols) right=\(rightBlackCols) centerLum=\(Int(centerLum)) threshold=\(Int(blackThreshold))")

        var finalCropX: CGFloat = 0
        var finalCropY: CGFloat = 0
        var finalCropW: CGFloat = 1
        var finalCropH: CGFloat = 1

        if hasHorizontalBand {
            let leftRatio  = CGFloat(leftBlackCols)  / CGFloat(width)
            let rightRatio = CGFloat(rightBlackCols) / CGFloat(width)
            let margin     = min(leftRatio, rightRatio)
            finalCropX     = margin
            finalCropW     = 1 - margin * 2
        }

        if hasVerticalBand {
            let topRatio    = CGFloat(topBlackRows)    / CGFloat(height)
            let bottomRatio = CGFloat(bottomBlackRows) / CGFloat(height)
            let margin      = min(topRatio, bottomRatio)
            finalCropY      = margin
            finalCropH      = 1 - margin * 2
        }

        guard finalCropW < 0.98 || finalCropH < 0.98 else { return (nil, centerLum, eligible, signature) }

        // Bars never remove half the frame; a "crop" that tight is a logo or
        // title card on black, not letterboxing — vote no-crop instead.
        guard finalCropW >= 0.5, finalCropH >= 0.5 else {
            print("[cropdetect] implausible crop rejected (w=\(String(format: "%.2f", finalCropW)) h=\(String(format: "%.2f", finalCropH))) — logo/title frame, voting no-crop")
            return (nil, centerLum, eligible, signature)
        }

        return (CGRect(x: finalCropX, y: finalCropY, width: finalCropW, height: finalCropH), centerLum, eligible, signature)
    }
}
