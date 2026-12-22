// Vision: the request surface the camera helpers, the depth runner and the effects path use
// (Camera/Runtime.swift, Camera/GorEffects.swift, ThreeD/Depth.swift, ScreenCapture).
//
import Metal

// SOURCE OF EVERY SIGNATURE. Each class and function is Vision's documented Swift API: request
// initialisers, VNImageRequestHandler's three initialisers and perform(_:), and the observation
// properties each call site reads. Bodies are empty; nothing is analysed here.
//
// KNOWN LIMIT (stated so it is not mistaken for coverage): Apple types each request's `results` with
// its own observation class, and Swift does not allow a property to be overridden with a different
// type. One VNObservation class therefore carries every observation member and the concrete names are
// typealiases of it. A call site that confuses a face observation with a hand observation still
// typechecks; every label, arity and type around it does not.
//
// This proves signatures and types, not what Vision detects.

@_exported import Foundation
@_exported import CoreGraphics
@_exported import CoreVideo
@_exported import ImageIO
@_exported import CoreML

public typealias VNConfidence = Float

// MARK: - Observations
// Established by: VNFaceObservation (boundingBox: CGRect, landmarks: VNFaceLandmarks2D?, roll/yaw: NSNumber?),
// VNHumanHandPoseObservation (recognizedPoints(_:)), VNPixelBufferObservation (pixelBuffer: CVPixelBuffer),
// VNObservation (uuid, confidence).
open class VNObservation: NSObject {
    public override init() { super.init() }
    open var confidence: VNConfidence { 0 }
    open var uuid: UUID { UUID() }
    // face
    open var boundingBox: CGRect { .zero }
    open var landmarks: VNFaceLandmarks2D? { nil }
    open var roll: NSNumber? { nil }
    open var yaw: NSNumber? { nil }
    open var pitch: NSNumber? { nil }
    // hand pose
    open func recognizedPoints(_ region: VNHumanHandPoseObservation.JointName) throws -> [VNHumanHandPoseObservation.JointName: VNRecognizedPoint] { [:] }
    open var availableJointNames: [VNHumanHandPoseObservation.JointName] { [] }
    // pixel buffer
    open var pixelBuffer: CVPixelBuffer { fatalError("shim: not compiled on Linux") }
}

public typealias VNFaceObservation = VNObservation
public typealias VNPixelBufferObservation = VNObservation
public typealias VNHumanHandPoseObservation = VNObservation

// Established by: VNRecognizedPoint - location: CGPoint, confidence: VNConfidence.
open class VNRecognizedPoint: NSObject {
    open var location: CGPoint { .zero }
    open var confidence: VNConfidence { 0 }
}

// Established by: VNFaceLandmarks2D - allPoints: VNFaceLandmarkRegion2D?, leftEye, rightEye, nose...
open class VNFaceLandmarks2D: NSObject {
    open var allPoints: VNFaceLandmarkRegion2D? { nil }
}

// Established by: VNFaceLandmarkRegion2D - normalizedPoints: [CGPoint], pointCount: Int.
open class VNFaceLandmarkRegion2D: NSObject {
    open var normalizedPoints: [CGPoint] { [] }
    open var pointCount: Int { 0 }
}
public typealias VNFaceLandmarkRegion = VNFaceLandmarkRegion2D

extension VNHumanHandPoseObservation {
    // Established by: VNHumanHandPoseObservation.JointName - a struct wrapping a raw joint name
    // (wrist, thumbTip, indexTip, ...). The tree passes members of it to recognizedPoints(_:).
    public struct JointName: Hashable, RawRepresentable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let wrist = JointName(rawValue: "wrist")
        // Established by: VNHumanHandPoseObservation.JointName - the thumb/index/middle/ring/little
        // chain the camera's hand reader walks, plus `all`.
        public static let thumbCMC = JointName(rawValue: "thumbCMC")
        public static let thumbMP = JointName(rawValue: "thumbMP")
        public static let thumbIP = JointName(rawValue: "thumbIP")
        public static let indexMCP = JointName(rawValue: "indexMCP")
        public static let indexPIP = JointName(rawValue: "indexPIP")
        public static let indexDIP = JointName(rawValue: "indexDIP")
        public static let middleMCP = JointName(rawValue: "middleMCP")
        public static let middlePIP = JointName(rawValue: "middlePIP")
        public static let middleDIP = JointName(rawValue: "middleDIP")
        public static let ringMCP = JointName(rawValue: "ringMCP")
        public static let ringPIP = JointName(rawValue: "ringPIP")
        public static let ringDIP = JointName(rawValue: "ringDIP")
        public static let littleMCP = JointName(rawValue: "littleMCP")
        public static let littlePIP = JointName(rawValue: "littlePIP")
        public static let littleDIP = JointName(rawValue: "littleDIP")
        // `all` is the key that asks recognizedPoints for every joint, not a list of them.
        public static let all = JointName(rawValue: "all")
        public static let thumbTip = JointName(rawValue: "thumbTip")
        public static let indexTip = JointName(rawValue: "indexTip")
        public static let middleTip = JointName(rawValue: "middleTip")
        public static let ringTip = JointName(rawValue: "ringTip")
        public static let littleTip = JointName(rawValue: "littleTip")
    }
}

// MARK: - Requests
// Established by: VNRequest - init(completionHandler: VNRequestCompletionHandler?), var revision: Int,
// var results: [VNObservation]?. VNImageBasedRequest adds regionOfInterest: CGRect.
public typealias VNRequestCompletionHandler = (VNRequest, Error?) -> Void

open class VNRequest: NSObject {
    public init(completionHandler: VNRequestCompletionHandler? = nil) { super.init() }
    public override init() { super.init() }
    open var revision: Int = 1
    open var results: [VNObservation]? { nil }
    open var usesCPUOnly: Bool = false
    // Established by: VNRequest.cancel() - the app cancels in-flight requests on teardown.
    open func cancel() {}
    // Established by: VNRequest.setComputeDevice(_:for:) - the app pins a stage to a compute device.
    open func setComputeDevice(_ device: MTLDevice?, for stage: VNComputeStage) {}
}

// Established by: Vision's VNDetectFaceRectanglesRequestRevision3 (Int), assigned to VNRequest.revision.
public let VNDetectFaceRectanglesRequestRevision3: Int = 3

open class VNImageBasedRequest: VNRequest {
    open var regionOfInterest: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1)
}

open class VNDetectFaceRectanglesRequest: VNImageBasedRequest {}
open class VNDetectFaceLandmarksRequest: VNImageBasedRequest {}

// Established by: VNDetectHumanHandPoseRequest - var maximumHandCount: Int.
open class VNDetectHumanHandPoseRequest: VNImageBasedRequest {
    open var maximumHandCount: Int = 1
}

// Established by: VNGeneratePersonSegmentationRequest - qualityLevel: QualityLevel,
// outputPixelFormat: OSType.
open class VNGeneratePersonSegmentationRequest: VNImageBasedRequest {
    public enum QualityLevel: Int {
        case accurate = 0
        case balanced = 1
        case fast = 2
    }
    open var qualityLevel: QualityLevel = .accurate
    open var outputPixelFormat: OSType = 0
}

// Established by: VNCoreMLRequest - init(model: VNCoreMLModel, completionHandler: VNRequestCompletionHandler?),
// var imageCropAndScaleOption: ImageCropAndScaleOption.
open class VNCoreMLRequest: VNImageBasedRequest {
    public enum ImageCropAndScaleOption: UInt {
        case centerCrop = 0
        case scaleFit = 1
        case scaleFill = 2
    }
    public init(model: VNCoreMLModel, completionHandler: VNRequestCompletionHandler? = nil) {
        super.init(completionHandler: completionHandler)
        self.model = model
    }
    public override init() { super.init() }
    open private(set) var model: VNCoreMLModel?
    open var imageCropAndScaleOption: ImageCropAndScaleOption = .centerCrop
}

// Established by: VNCoreMLModel - init(for model: MLModel) throws.
open class VNCoreMLModel: NSObject {
    public init(for model: MLModel) throws { super.init() }
}

// Established by: VNImageRequestHandler -
//   init(cvPixelBuffer:options:), init(cvPixelBuffer:orientation:options:), init(cgImage:options:),
//   init(url:options:), func perform(_ requests: [VNRequest]) throws.
public struct VNImageOption: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let cameraIntrinsicMatrix = VNImageOption(rawValue: "cameraIntrinsicMatrix")
    public static let properties = VNImageOption(rawValue: "properties")
    public static let ciContext = VNImageOption(rawValue: "ciContext")
}

open class VNImageRequestHandler: NSObject {
    public init(cvPixelBuffer pixelBuffer: CVPixelBuffer, options: [VNImageOption: Any] = [:]) { super.init() }
    public init(cvPixelBuffer pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation,
                options: [VNImageOption: Any] = [:]) { super.init() }
    public init(cgImage image: CGImage, options: [VNImageOption: Any] = [:]) { super.init() }
    public init(url: URL, options: [VNImageOption: Any] = [:]) { super.init() }
    open func perform(_ requests: [VNRequest]) throws {}
}

// Established by: VNRequest - supportedComputeStageDevices: [VNComputeStage : [MLComputeDevice]] (macOS 14+).
public struct VNComputeStage: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let main = VNComputeStage(rawValue: "VNComputeStageMain")
    public static let postProcessing = VNComputeStage(rawValue: "VNComputeStagePostProcessing")
}

public extension VNRequest {
    var supportedComputeStageDevices: [VNComputeStage: [MLComputeDevice]] { [:] }
}
