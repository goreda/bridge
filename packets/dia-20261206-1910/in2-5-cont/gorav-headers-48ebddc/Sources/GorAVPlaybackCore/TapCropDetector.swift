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
