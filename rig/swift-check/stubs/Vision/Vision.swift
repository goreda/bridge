// Vision: the request and observation surface used by gor's camera, effects, and depth paths.
//
// This module is a typecheck shim only. It has no Vision implementation. Result observations are
// type-erased to VNObservation because pure-Swift Linux shims cannot express Apple's Objective-C
// covariant results properties. That limitation is kept explicit rather than assigning fake results.

@_exported import Foundation
@_exported import CoreGraphics
@_exported import CoreVideo
@_exported import ImageIO
@_exported import CoreML

public typealias VNConfidence = Float

@inline(never)
private func unavailable(_ member: StaticString = #function) -> Never {
    fatalError("Vision typecheck shim has no runtime implementation: \(member)")
}

// MARK: - Observation types

open class VNObservation: NSObject {
    public override init() { unavailable() }

    open var confidence: VNConfidence { unavailable() }
    open var uuid: UUID { unavailable() }

    // The concrete Vision observation classes expose these on separate subclasses. The shared surface
    // here is only the documented type-erasure boundary described above.
    open var boundingBox: CGRect { unavailable() }
    open var landmarks: VNFaceLandmarks2D? { unavailable() }
    open var roll: NSNumber? { unavailable() }
    open var yaw: NSNumber? { unavailable() }
    open var pitch: NSNumber? { unavailable() }
    open var pixelBuffer: CVPixelBuffer { unavailable() }

    open func recognizedPoints(_ groupName: JointsGroupName) throws -> [JointName: VNRecognizedPoint] {
        unavailable()
    }
    open var availableJointNames: [JointName] { unavailable() }
}

public typealias VNFaceObservation = VNObservation
// Established by: VNPixelBufferObservation - Vision documents it as its own class, a VNObservation whose
// payload is `var pixelBuffer: CVPixelBuffer`. It was a typealias here, which accepts any VNObservation where
// the real type is required: a stub that says "checked" and proves nothing.
open class VNPixelBufferObservation: VNObservation {}
public typealias VNHumanHandPoseObservation = VNObservation

open class VNFaceLandmarks: NSObject {
    public override init() { unavailable() }
    open var confidence: VNConfidence { unavailable() }
}

open class VNFaceLandmarks2D: VNFaceLandmarks {
    open var allPoints: VNFaceLandmarkRegion2D? { unavailable() }
    open var faceContour: VNFaceLandmarkRegion2D? { unavailable() }
    open var leftEye: VNFaceLandmarkRegion2D? { unavailable() }
    open var rightEye: VNFaceLandmarkRegion2D? { unavailable() }
    open var leftEyebrow: VNFaceLandmarkRegion2D? { unavailable() }
    open var rightEyebrow: VNFaceLandmarkRegion2D? { unavailable() }
    open var nose: VNFaceLandmarkRegion2D? { unavailable() }
    open var noseCrest: VNFaceLandmarkRegion2D? { unavailable() }
    open var medianLine: VNFaceLandmarkRegion2D? { unavailable() }
    open var outerLips: VNFaceLandmarkRegion2D? { unavailable() }
    open var innerLips: VNFaceLandmarkRegion2D? { unavailable() }
    open var leftPupil: VNFaceLandmarkRegion2D? { unavailable() }
    open var rightPupil: VNFaceLandmarkRegion2D? { unavailable() }
}

open class VNFaceLandmarkRegion: NSObject {
    public override init() { unavailable() }
    open var pointCount: Int { unavailable() }
}

open class VNFaceLandmarkRegion2D: VNFaceLandmarkRegion {
    open var normalizedPoints: [CGPoint] { unavailable() }
}

open class VNPoint: NSObject {
    public override init() { unavailable() }
    open var location: CGPoint { unavailable() }
}

open class VNDetectedPoint: VNPoint {
    open var confidence: VNConfidence { unavailable() }
}

open class VNRecognizedPoint: VNDetectedPoint {}

public struct VNRecognizedPointKey: RawRepresentable, Hashable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}

public struct VNRecognizedPointGroupKey: RawRepresentable, Hashable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}

public extension VNObservation {
    struct JointName: RawRepresentable, Hashable {
        public let rawValue: VNRecognizedPointKey
        public init(rawValue: VNRecognizedPointKey) { self.rawValue = rawValue }

        public static var wrist: JointName { unavailable() }
        public static var thumbCMC: JointName { unavailable() }
        public static var thumbMP: JointName { unavailable() }
        public static var thumbIP: JointName { unavailable() }
        public static var thumbTip: JointName { unavailable() }
        public static var indexMCP: JointName { unavailable() }
        public static var indexPIP: JointName { unavailable() }
        public static var indexDIP: JointName { unavailable() }
        public static var indexTip: JointName { unavailable() }
        public static var middleMCP: JointName { unavailable() }
        public static var middlePIP: JointName { unavailable() }
        public static var middleDIP: JointName { unavailable() }
        public static var middleTip: JointName { unavailable() }
        public static var ringMCP: JointName { unavailable() }
        public static var ringPIP: JointName { unavailable() }
        public static var ringDIP: JointName { unavailable() }
        public static var ringTip: JointName { unavailable() }
        public static var littleMCP: JointName { unavailable() }
        public static var littlePIP: JointName { unavailable() }
        public static var littleDIP: JointName { unavailable() }
        public static var littleTip: JointName { unavailable() }
    }

    struct JointsGroupName: RawRepresentable, Hashable {
        public let rawValue: VNRecognizedPointGroupKey
        public init(rawValue: VNRecognizedPointGroupKey) { self.rawValue = rawValue }
        public static var all: JointsGroupName { unavailable() }
    }
}

// MARK: - Request types

public typealias VNRequestCompletionHandler = (VNRequest, Error?) -> Void

open class VNRequest: NSObject {
    public init(completionHandler: VNRequestCompletionHandler? = nil) { super.init() }
    public override init() { super.init() }

    open var completionHandler: VNRequestCompletionHandler? {
        get { unavailable() }
        set { unavailable() }
    }
    open var preferBackgroundProcessing: Bool {
        get { unavailable() }
        set { unavailable() }
    }
    open var results: [VNObservation]? { unavailable() }
    open var revision: Int {
        get { unavailable() }
        set { unavailable() }
    }
    open var usesCPUOnly: Bool {
        get { unavailable() }
        set { unavailable() }
    }
}

open class VNImageBasedRequest: VNRequest {
    open var regionOfInterest: CGRect {
        get { unavailable() }
        set { unavailable() }
    }
}

open class VNStatefulRequest: VNImageBasedRequest {}
open class VNDetectFaceRectanglesRequest: VNImageBasedRequest {}
open class VNDetectFaceLandmarksRequest: VNImageBasedRequest {}

open class VNDetectHumanHandPoseRequest: VNImageBasedRequest {
    open var maximumHandCount: Int {
        get { unavailable() }
        set { unavailable() }
    }
}

open class VNGeneratePersonSegmentationRequest: VNStatefulRequest {
    public enum QualityLevel: Int {
        case accurate = 0
        case balanced = 1
        case fast = 2
    }

    open var qualityLevel: QualityLevel {
        get { unavailable() }
        set { unavailable() }
    }
    open var outputPixelFormat: OSType {
        get { unavailable() }
        set { unavailable() }
    }
}

open class VNCoreMLModel: NSObject {
    public init(for model: MLModel) throws { unavailable() }
}

open class VNCoreMLRequest: VNImageBasedRequest {
    public enum ImageCropAndScaleOption: UInt {
        case centerCrop = 0
        case scaleFit = 1
        case scaleFill = 2
    }

    public override init(completionHandler: VNRequestCompletionHandler? = nil) {
        super.init(completionHandler: completionHandler)
    }

    public init(model: VNCoreMLModel, completionHandler: VNRequestCompletionHandler? = nil) {
        unavailable()
    }

    open private(set) var model: VNCoreMLModel? {
        get { unavailable() }
        set { unavailable() }
    }
    open var imageCropAndScaleOption: ImageCropAndScaleOption {
        get { unavailable() }
        set { unavailable() }
    }
}

// MARK: - Image request handling

public struct VNImageOption: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let cameraIntrinsicMatrix = VNImageOption(rawValue: "cameraIntrinsicMatrix")
    public static let properties = VNImageOption(rawValue: "properties")
    public static let ciContext = VNImageOption(rawValue: "ciContext")
}

open class VNImageRequestHandler: NSObject {
    public init(cvPixelBuffer: CVPixelBuffer, options: [VNImageOption: Any] = [:]) { unavailable() }
    public init(cvPixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation,
                options: [VNImageOption: Any] = [:]) { unavailable() }
    public init(cgImage: CGImage, options: [VNImageOption: Any] = [:]) { unavailable() }
    public init(url: URL, options: [VNImageOption: Any] = [:]) { unavailable() }

    open func perform(_ requests: [VNRequest]) throws { unavailable() }
}

// The app uses revision 3 explicitly for face rectangles. Its value is owned by Vision and is not
// guessed in this shim.
public var VNDetectFaceRectanglesRequestRevision3: Int { unavailable() }
