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

    /// frameQueue: one captured frame; deliver gets the processed frame (or the original when processing failed).
    func process(_ pixels: CVPixelBuffer, at time: CMTime, blur: Int, light: Int, deliver: @escaping (CVPixelBuffer, CMTime) -> Void) {
        lock.lock()
        if busy { dropped += 1; lock.unlock(); return }
        busy = true
        lock.unlock()
        queue.async {
            let started: CFTimeInterval = CACurrentMediaTime()
            let out: CVPixelBuffer = self.render(pixels, blur: blur, light: light) ?? pixels
            deliver(out, time)
            self.note(CACurrentMediaTime() - started, blur: blur, light: light)
            self.lock.lock(); self.busy = false; self.lock.unlock()
        }
    }

    /// Called when both levels go to 0: the mask and the buffers are released.
    func reset() {
        queue.async {
            self.mask = nil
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
        return CIImage(cvPixelBuffer: result.pixelBuffer)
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
