// Camera/GorEffects.swift
// gor's own camera effects (background blur, studio light), run in the camera helper before the view, the pip and the recording.
// Uses: CoreImage, CoreMedia, CoreVideo, Foundation, QuartzCore, Vision
// Engine: none
import CoreImage
import CoreMedia
import CoreVideo
import Foundation
import QuartzCore
import Vision

// Owner 2026-12-06 15:17 (translated): background blur and studio light opened the macOS panel and had to be switched on there;
// "they should switch on directly from the gor menu item, and the background blur setting should be set there too; we should not
// go back and forth between two control panels." Apple's Portrait and Studio Light are read-only for apps (only the system Video
// Effects panel switches them), so gor draws its own: Vision person segmentation gives the person mask, Core Image on the GPU
// blurs or relights the room around it. Helper process only (the device owner); one frame in flight on its own queue, a frame
// that arrives while the previous one is still processed is dropped and counted, so capture never waits. Level 0 = no work at
// all. The mask is refreshed every second frame and reused in between (person outlines move slowly; this halves the Vision
// cost). Cost and its measurement: one "[camera] helper: effects" line every 5 s with frames, ms per frame and drops.
final class CameraGorEffects {
    /// Menu levels 0 off, 1 low, 2 medium, 3 high.
    static func blurSigma(_ level: Int) -> Double {
        let table: [Double] = [0, 6, 12, 20]
        return table[max(0, min(3, level))]
    }
    static func lightGain(_ level: Int) -> (person: Double, room: Double) {
        let person: [Double] = [0, 0.25, 0.45, 0.70]
        let room: [Double] = [0, -0.15, -0.30, -0.50]
        let index: Int = max(0, min(3, level))
        return (person[index], room[index])
    }

    private let sink: CameraHelperSink
    private let queue = DispatchQueue(label: "gor.camera-helper.effects", qos: .userInitiated)
    private let lock = NSLock()
    private var busy: Bool = false
    private var dropped: Int = 0
    // queue only
    private lazy var context: CIContext = CIContext(options: [.cacheIntermediates: false])
    private var pool: CVPixelBufferPool?
        private var poolWidth: Int = 0
    private var poolHeight: Int = 0
    private var mask: CIImage?
    /// H-0761 (in2 P2): temporal EMA + hysteresis on the person mask, so the blur edge stops flickering. Queue only.
    private var smoother: MaskSmoother?
    private var featherLevel: Int = 1
    private var statMasks: Int = 0
    private var statFlips: Int = 0
    private var statAlpha: Float = 0
        private var frameIndex: Int = 0
    private var segmentation: AnyObject?
        private var statFrames: Int = 0
    private var statMS: Double = 0
    private var statSince: CFTimeInterval = 0
    private var warned: Bool = false

    init(sink: CameraHelperSink) {
        self.sink = sink
    }

    private func log(_ message: String) { sink.send(CameraHelperIPC.Event(ev: "log", channel: "direct", message: message)) }

    /// One captured frame crossing to the effects queue. CVPixelBuffer is a refcounted CoreVideo image and nothing writes
    /// into it: the camera callback keeps reading the same buffer for the Vision passes (Runtime.swift, after this call) and
    /// this queue only reads it too, while holding the reference keeps the pool from handing the buffer out again.
    ///
    /// The handoff is carried as an explicitly retained pointer rather than as a value the closure captures: a captured
    /// CVPixelBuffer is a non-Sendable capture, which Swift 6 counts as an error (log 1fd01205, 17 lines), and the box that
    /// used to silence it was an @unchecked conformance, which states a promise instead of transferring ownership. Here the
    /// +1 from passRetained is what keeps the pool from reusing the buffer, and takeRetainedValue consumes exactly that +1 on
    /// the queue, so the lifetime is the same as the capture it replaces and no conformance is claimed anywhere.
    private static func handOff(_ pixels: CVPixelBuffer) -> UInt {
        UInt(bitPattern: Unmanaged.passRetained(pixels).toOpaque())
    }

    private static func takeHanded(_ raw: UInt) -> CVPixelBuffer {
        guard let opaque = UnsafeRawPointer(bitPattern: raw) else {
            preconditionFailure("handed pixel buffer pointer must never be null")
        }
        return Unmanaged<CVPixelBuffer>.fromOpaque(opaque).takeRetainedValue()
    }

    /// frameQueue: one captured frame; deliver gets the processed frame (or the original when processing failed).
    func process(_ pixels: CVPixelBuffer, at time: CMTime, blur: Int, light: Int, deliver: @escaping (CVPixelBuffer, CMTime) -> Void) {
        lock.lock()
        if busy { dropped += 1; lock.unlock(); return }
        busy = true
        lock.unlock()
        let handed = Self.handOff(pixels)
        queue.async {
            let buffer = Self.takeHanded(handed)
            let started: CFTimeInterval = CACurrentMediaTime()
            let out: CVPixelBuffer = self.render(buffer, blur: blur, light: light) ?? buffer
            deliver(out, time)
            self.note(CACurrentMediaTime() - started, blur: blur, light: light)
            self.lock.lock(); self.busy = false; self.lock.unlock()
        }
    }

    /// Called when both levels go to 0: the mask and the buffers are released.
    func reset() {
        queue.async {
            self.mask = nil
            self.smoother = nil
            self.pool = nil
            self.segmentation = nil
            self.statSince = 0
        }
    }

    private func note(_ seconds: Double, blur: Int, light: Int) {
        statFrames += 1
        statMS += seconds * 1000
        let now: CFTimeInterval = CACurrentMediaTime()
        if statSince == 0 { statSince = now; return }
        guard now - statSince >= 5 else { return }
        lock.lock(); let drops: Int = dropped; dropped = 0; lock.unlock()
        let each: Double = statMS / Double(max(1, statFrames))
        log("[camera] helper: effects blur=\(blur) light=\(light): \(statFrames) frames in \(Int(now - statSince)) s, \(String(format: "%.1f", each)) ms each, \(drops) dropped")
        if statMasks > 0 {
            log("[effects] mask smooth alpha=\(String(format: "%.2f", Double(statAlpha))) flicker=\(statFlips) (pixel flips in \(statMasks) masks)")
            statMasks = 0; statFlips = 0
        }
        statFrames = 0; statMS = 0; statSince = now
    }

    private func segment(_ pixels: CVPixelBuffer) -> CIImage? {
        guard #available(macOS 12.0, *) else {
            if !warned { warned = true; log("[camera] helper: effects need macOS 12 (person segmentation); frames pass unchanged") }
            return nil
        }
        let request: VNGeneratePersonSegmentationRequest
        if let made = segmentation as? VNGeneratePersonSegmentationRequest {
            request = made
        } else {
            let made: VNGeneratePersonSegmentationRequest = VNGeneratePersonSegmentationRequest()
            made.qualityLevel = .balanced
            made.outputPixelFormat = kCVPixelFormatType_OneComponent8
            segmentation = made
            request = made
            log("[camera] helper: effects person segmentation ready (balanced, mask every 2nd frame)")
        }
        let handler: VNImageRequestHandler = VNImageRequestHandler(cvPixelBuffer: pixels, orientation: .up, options: [:])
        do {
            try handler.perform([request])
        } catch {
            if !warned { warned = true; log("[camera] helper: person segmentation failed (\((error as NSError).code)); frames pass unchanged") }
            return nil
        }
        guard let result = request.results?.first else { return nil }
        return smooth(result.pixelBuffer) ?? CIImage(cvPixelBuffer: result.pixelBuffer)
    }

    /// H-0761: the Vision mask (8-bit, one component) goes through MaskSmoother; the binarized result gets a feather of MaskSmoother.featherRadius(level:width:)
    /// so the blend edge is soft but stable. Any other pixel format keeps the raw mask (nil here).
    private func smooth(_ pixelBuffer: CVPixelBuffer) -> CIImage? {
        guard CVPixelBufferGetPixelFormatType(pixelBuffer) == kCVPixelFormatType_OneComponent8 else { return nil }
        let w: Int = CVPixelBufferGetWidth(pixelBuffer)
        let h: Int = CVPixelBufferGetHeight(pixelBuffer)
        guard w > 0, h > 0 else { return nil }
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return nil }
        let stride: Int = CVPixelBufferGetBytesPerRow(pixelBuffer)
        var input = [Float](repeating: 0, count: w * h)
        for y in 0..<h {
            let row = base.advanced(by: y * stride).assumingMemoryBound(to: UInt8.self)
            for x in 0..<w { input[y * w + x] = Float(row[x]) / 255 }
        }
        if smoother == nil || smoother?.width != w || smoother?.height != h { smoother = MaskSmoother(width: w, height: h) }
        guard let out = smoother?.step(input) else { return nil }
        statMasks += 1
        statFlips += smoother?.lastFlips ?? 0
        statAlpha = smoother?.lastAlpha ?? 0
        var bytes = [UInt8](repeating: 0, count: w * h)
        for i in 0..<(w * h) { bytes[i] = out[i] > 0.5 ? 255 : 0 }
        let image: CIImage = CIImage(bitmapData: Data(bytes), bytesPerRow: w, size: CGSize(width: w, height: h), format: .L8, colorSpace: nil)
        let radius: Float = MaskSmoother.featherRadius(level: featherLevel, width: w)
        guard radius > 0 else { return image }
        return image.clampedToExtent().applyingGaussianBlur(sigma: Double(radius)).cropped(to: image.extent)
    }

    private func buffer(_ width: Int, _ height: Int) -> CVPixelBuffer? {
        if pool == nil || poolWidth != width || poolHeight != height {
            let attributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: width,
                kCVPixelBufferHeightKey as String: height,
                kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
                ]
            var made: CVPixelBufferPool?
                CVPixelBufferPoolCreate(kCFAllocatorDefault, nil, attributes as CFDictionary, &made)
            pool = made
            poolWidth = width
            poolHeight = height
        }
        guard let pool else { return nil }
        var out: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &out)
        return out
    }

    private func render(_ pixels: CVPixelBuffer, blur: Int, light: Int) -> CVPixelBuffer? {
        guard blur > 0 || light > 0 else { return nil }
        let width: Int = CVPixelBufferGetWidth(pixels)
        let height: Int = CVPixelBufferGetHeight(pixels)
        frameIndex &+= 1
        featherLevel = blur > 0 ? blur : light
        if mask == nil || frameIndex % 2 == 0, let fresh = segment(pixels) { mask = fresh }
        guard let found = mask, found.extent.width > 0, found.extent.height > 0 else { return nil }
        let source: CIImage = CIImage(cvPixelBuffer: pixels)
        let sx: CGFloat = CGFloat(width) / found.extent.width
        let sy: CGFloat = CGFloat(height) / found.extent.height
        let scaled: CIImage = found.transformed(by: CGAffineTransform(scaleX: sx, y: sy))
        var person: CIImage = source
        var room: CIImage = source
        if blur > 0 {
            room = source.clampedToExtent().applyingGaussianBlur(sigma: Self.blurSigma(blur)).cropped(to: source.extent)
        }
        if light > 0 {
            let gain = Self.lightGain(light)
            person = source.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: gain.person])
            .applyingFilter("CIVibrance", parameters: ["inputAmount": 0.2])
            room = room.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: gain.room])
        }
        let blended: CIImage = person.applyingFilter("CIBlendWithMask", parameters: [
        kCIInputBackgroundImageKey: room,
            kCIInputMaskImageKey: scaled,
            ])
        guard let out = buffer(width, height) else { return nil }
        context.render(blended, to: out)
        return out
    }
}

// MARK: - MaskSmoother.swift

// H-0761 (in2 P2, bridge 51774fa4), integrated 2026-12-06 into the GorEffects mask path: pure Float
// functions for gor's background blur / studio light mask stability.
// Foundation only, no new imports. Target context: GorEffects.swift @ blob
// e2f6b47de127b2a72dcd52047c196181ba552c2c (hash-verified against the TASK).
//
// MaskSmoother semantics (packet rules, pinned):
// - Temporal EMA per pixel. alpha = 0.9 when the frame's mean absolute
//   change against the smoothed state EXCEEDS 0.08 (fast move: follow the
//   person), else 0.6. "Exceeds" is strictly greater.
// - Hysteresis on the smoothed value: a pixel turns ON above 0.55 and OFF
//   below 0.45 (strictly); between the thresholds it keeps its state.
// - Initial state: EMA zeros, all pixels off (no first-frame special case).
// - Output: the binarized mask (1 on, 0 off).
// - reset() returns to the initial state.


struct MaskSmoother {
    let width: Int
    let height: Int
    private var ema: [Float]
    private var on: [Bool]
    /// goreda addition for the "[effects] mask smooth" log: the alpha chosen by the last step() and how many pixels flipped on/off in it.
    private(set) var lastAlpha: Float = 0
    private(set) var lastFlips: Int = 0

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        self.ema = [Float](repeating: 0, count: width * height)
        self.on = [Bool](repeating: false, count: width * height)
    }

    mutating func reset() {
        ema = [Float](repeating: 0, count: width * height)
        on = [Bool](repeating: false, count: width * height)
        lastAlpha = 0
        lastFlips = 0
    }

    /// One frame in, the stable binarized mask out.
    mutating func step(_ mask: [Float]) -> [Float] {
        precondition(mask.count == width * height, "mask size mismatch")
        var change: Float = 0
        for i in 0..<mask.count { change += abs(mask[i] - ema[i]) }
        let alpha: Float = change / Float(mask.count) > 0.08 ? 0.9 : 0.6
        lastAlpha = alpha
        var flips = 0
        var out = [Float](repeating: 0, count: mask.count)
        for i in 0..<mask.count {
            let v = alpha * mask[i] + (1 - alpha) * ema[i]
            ema[i] = v
            let was = on[i]
            if v > 0.55 { on[i] = true }
            else if v < 0.45 { on[i] = false }
            if on[i] != was { flips += 1 }
            out[i] = on[i] ? 1 : 0
        }
        lastFlips = flips
        return out
    }

    /// Blur feather radius: level 1...3 is about 0.4 / 0.8 / 1.4 percent of
    /// the mask width, never below 1 pixel; level outside 1...3 returns 0.
    static func featherRadius(level: Int, width: Int) -> Float {
        let table: [Int: Float] = [1: 0.004, 2: 0.008, 3: 0.014]
        guard let frac = table[level] else { return 0 }
        return max(1, frac * Float(width))
    }
}
