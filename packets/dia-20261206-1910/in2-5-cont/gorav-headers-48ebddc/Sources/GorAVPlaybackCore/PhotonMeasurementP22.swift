import Foundation

/// DR-0017: P22 layout extension for the measured photon source statistics.
/// The first 64 bytes mirror the GPU measurement ticket wire exactly
/// (sigma: 8 x Float32 little-endian @0, counts: 8 x UInt32 little-endian @32);
/// a validity mask word and a zero reserved word follow. One declared layout is
/// the single source of truth for the Swift consumer, the MSL apply kernel and
/// the Linux witness - no guessed P22 offsets anywhere.
///
/// Semantics (lane b stock-field constraints, measured 36-combo proof):
/// - A bin is SUPPORTED iff counts[i] >= 32 and sigma[i] is finite and >= 0.
///   Zero-count/under-count bins are MISSING data, never zero grain: the mask
///   bit stays clear and interpolation skips the bin.
/// - sourceCellPixels is NEVER synthesized from residual sigma; it stays nil
///   until a validated spatial-fit estimator exists (NEXT-GATES gate 2).
/// - Interpolation uses supported bins only, with knots at the bin centers
///   (i+0.5)/8, clamping to the nearest supported value outside the range.
