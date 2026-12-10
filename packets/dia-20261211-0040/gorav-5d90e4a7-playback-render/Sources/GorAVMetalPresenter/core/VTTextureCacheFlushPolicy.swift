// P30 CANDIDATE v3 (source-only). Pure value type: no CoreVideo, no Metal.
// Replaces the unconditional per-frame CVMetalTextureCacheFlush in MetalRenderer's VT conversion lane.
// Flush only when texture geometry or pixel format differs from the last flushed frame (the first frame
// counts as different). No frame-count interval. vtTextureCache is created once (vtCacheLocked) and never
// recreated in this source, so there is no cache-recreation point to reset from; no reset() is provided.
public struct VTTextureCacheFlushPolicy: Equatable, Sendable {
    private var last: Key? = nil
    private struct Key: Equatable, Sendable { var w: Int; var h: Int; var fmt: UInt32 }
    public init() {}
    public mutating func shouldFlush(width: Int, height: Int, cvPixelFormat: UInt32) -> Bool {
        let key = Key(w: width, h: height, fmt: cvPixelFormat)
        if last == key { return false }
        last = key; return true
    }
}
