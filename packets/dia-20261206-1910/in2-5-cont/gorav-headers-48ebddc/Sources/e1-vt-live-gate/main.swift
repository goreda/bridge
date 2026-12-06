// AUTHORED NEW (2026-11-16, P30/W3, arch-197a item 2 + arch-197c).
// e1-vt-live-gate: the CI proof for the VT zero-copy lane. Drives the REAL
// live path over one fixture:
//   FFmpegSoftwareDecoder (armed GORAV_VT_ZEROCOPY=1, ffmpeg VT hwaccel)
//     -> ShellFrameSource (vtZeroCopyPayload first try, typed fallbacks)
//     -> MetalRenderer.upload(vtFrame:) (CVMetalTextureCache, offscreen)
// and asserts the gate the architect named: VTRECEIPT hwdec=videotoolbox,
// cpuCopies=0, cpuYUVtoRGB=0, iosurface>0, EVERY frame presented zero-copy,
// no fallback reason. Frame 1 round-trips readbackNative: the converted
// slot texture renders + reads back, so the GPU chain is proven EXECUTED,
// not merely encoded. The exact VTRECEIPT line is printed for ops.
// Any typed fallback is a gate FAILURE with the receipt's reason named.
// Off macOS (+Metal+CoreVideo) the binary is typed UNRUN (exit 77), the
// e1-headless convention.
import Foundation
import GorAVTestPixelEvidence

