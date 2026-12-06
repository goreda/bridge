import Foundation

// 195c-N6: explicit little-endian byte packing for FrameUniforms. This is the
// exact byte stream the Metal stage pass uploads; the layout is witnessed on
// Linux so the Mac compile (N1) reviews code against an already-green
// contract, not a guess. Reuses the versioned FrameUniformABI payload,
// 16 lanes x 4 bytes = 64 bytes.

