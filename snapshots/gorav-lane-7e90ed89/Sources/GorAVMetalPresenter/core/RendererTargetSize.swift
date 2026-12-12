// core/RendererTargetSize.swift
// Render target dimension admission.
// Uses: Foundation and existing module imports
// Engine: both
public struct RendererTargetSize: Equatable, Sendable {
    public let width: Int
    public let height: Int

    public init?(width: Int, height: Int, maximumSide: Int) {
        guard maximumSide > 0, width > 0, height > 0,
              width <= maximumSide, height <= maximumSide else { return nil }
        self.width = width
        self.height = height
    }
}

// Integer dimensions of an already acquired render target. No AppKit/Metal
// dependency so the admission boundary can be exercised off the GPU.
