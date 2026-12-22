// AVFoundation: the capture, reader, writer and image-generator surface gor's camera path, export
// encoders and the 3D preparation stage use.
//
// SOURCE OF EVERY SIGNATURE: AVFoundation's documented Swift API (AVCaptureDevice, AVCaptureSession,
// AVAssetWriter, AVAssetReader, AVURLAsset, AVAssetImageGenerator and the AVVideo* settings keys).
// The tree's call sites are the check. Bodies are empty or return nil/false: no media is captured,
// decoded or written here.
//
// This proves signatures and types, not what AVFoundation does with a frame.

@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics
@_exported import CoreMedia
@_exported import CoreVideo
@_exported import UniformTypeIdentifiers
@_exported import QuartzCore

// MARK: - Media and codec types
// Established by: AVMediaType - a struct wrapping a CFString (video, audio, text, subtitle, metadata).
public struct AVMediaType: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let video = AVMediaType(rawValue: "vide")
    public static let audio = AVMediaType(rawValue: "soun")
    public static let text = AVMediaType(rawValue: "text")
    public static let subtitle = AVMediaType(rawValue: "sbtl")
    public static let metadata = AVMediaType(rawValue: "meta")
}

// Established by: AVVideoCodecType - a struct wrapping a FourCharCode name (h264, hevc, proRes422...).
public struct AVVideoCodecType: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let h264 = AVVideoCodecType(rawValue: "avc1")
    public static let hevc = AVVideoCodecType(rawValue: "hvc1")
    public static let jpeg = AVVideoCodecType(rawValue: "jpeg")
    public static let proRes422 = AVVideoCodecType(rawValue: "apcn")
    public static let proRes422LT = AVVideoCodecType(rawValue: "apcs")
    public static let proRes422HQ = AVVideoCodecType(rawValue: "apch")
    public static let proRes4444 = AVVideoCodecType(rawValue: "ap4h")
}

// Established by: AVFileType - a struct wrapping a UTI string.
public struct AVFileType: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let mp4 = AVFileType(rawValue: "public.mpeg-4")
    public static let mov = AVFileType(rawValue: "com.apple.quicktime-movie")
    public static let m4v = AVFileType(rawValue: "com.apple.m4v-video")
}

// MARK: - Authorization
// Established by: AVAuthorizationStatus - notDetermined, restricted, denied, authorized.
public enum AVAuthorizationStatus: Int {
    case notDetermined = 0
    case restricted = 1
    case denied = 2
    case authorized = 3
}

// MARK: - Assets
// Established by: AVAsset - var url: URL { get }, var duration: CMTime { get },
// var tracks: [AVAssetTrack] { get }, func track(withTrackID:) -> AVAssetTrack?,
// func tracks(withMediaType:) -> [AVAssetTrack].
open class AVAsset: NSObject {
    open var url: URL { URL(fileURLWithPath: "/") }
    open var duration: CMTime { .zero }
    open var tracks: [AVAssetTrack] { [] }
    open var isPlayable: Bool { false }
    open var isReadable: Bool { false }
    open func track(withTrackID trackID: Int32) -> AVAssetTrack? { nil }
    open func tracks(withMediaType mediaType: AVMediaType) -> [AVAssetTrack] { [] }
}

// Established by: AVURLAsset - init(url:options:).
open class AVURLAsset: AVAsset {
    public init(url: URL, options: [String: Any]? = nil) { super.init() }
}

// Established by: AVAssetTrack - var mediaType: AVMediaType { get }, var naturalSize: CGSize { get },
// var preferredTransform: CGAffineTransform { get }, var nominalFrameRate: Float { get },
// var minFrameDuration: CMTime { get }, var timeRange: CMTimeRange { get }, var trackID: CInt { get },
// var formatDescriptions: [Any] { get }.
open class AVAssetTrack: NSObject {
    open var mediaType: AVMediaType { AVMediaType(rawValue: "") }
    open var naturalSize: CGSize { .zero }
    open var preferredTransform: CGAffineTransform { .identity }
    open var nominalFrameRate: Float { 0 }
    open var minFrameDuration: CMTime { .zero }
    open var timeRange: CMTimeRange { .zero }
    open var trackID: CInt { 0 }
    open var formatDescriptions: [Any] { [] }
    open var isEnabled: Bool { true }
}

// MARK: - Readers
// Established by: AVAssetReader - init(asset:) throws, var status: Status, var error: Error?,
// func canAdd(_:) -> Bool, func add(_:), func startReading() -> Bool, func cancelReading(),
// var timeRange: CMTimeRange.
open class AVAssetReader: NSObject {
    public enum Status: Int {
        case unknown = 0
        case reading = 1
        case completed = 2
        case failed = 3
        case cancelled = 4
    }
    public init(asset: AVAsset) throws { super.init() }
    open var status: Status { .unknown }
    open var error: Error? { nil }
    open var timeRange: CMTimeRange = .zero
    open func canAdd(_ output: AVAssetReaderOutput) -> Bool { false }
    open func add(_ output: AVAssetReaderOutput) {}
    open func startReading() -> Bool { false }
    open func cancelReading() {}
}

// Established by: AVAssetReaderOutput - var alwaysCopiesSampleData: Bool { get set },
// func copyNextSampleBuffer() -> CMSampleBuffer?.
open class AVAssetReaderOutput: NSObject {
    open var alwaysCopiesSampleData: Bool = true
    open func copyNextSampleBuffer() -> CMSampleBuffer? { nil }
}

// Established by: AVAssetReaderTrackOutput - init(track:outputSettings:).
open class AVAssetReaderTrackOutput: AVAssetReaderOutput {
    public init(track: AVAssetTrack, outputSettings: [String: Any]?) { super.init() }
}

// MARK: - Writers
// Established by: AVAssetWriter - init(outputURL:fileType:) throws, init(contentType:) throws,
// var status: Status, var error: Error?, func canAdd(_:) -> Bool, func add(_:),
// func startWriting() -> Bool, func startSession(atSourceTime: CMTime),
// func finishWriting(completionHandler: @escaping () -> Void), func cancelWriting(),
// var shouldOptimizeForNetworkUse: Bool, var delegate: AVAssetWriterDelegate?.
open class AVAssetWriter: NSObject {
    public enum Status: Int {
        case unknown = 0
        case writing = 1
        case completed = 2
        case failed = 3
        case cancelled = 4
    }
    public init(outputURL: URL, fileType: AVFileType) throws { super.init() }
    public init(contentType: UTType) throws { super.init() }
    open var status: Status { .unknown }
    open var error: Error? { nil }
    open var shouldOptimizeForNetworkUse: Bool = false
    open var movieFragmentInterval: CMTime = .zero
    open weak var delegate: AVAssetWriterDelegate?
    open func canAdd(_ input: AVAssetWriterInput) -> Bool { false }
    open func add(_ input: AVAssetWriterInput) {}
    open func startWriting() -> Bool { false }
    open func startSession(atSourceTime startTime: CMTime) {}
    open func finishWriting(completionHandler handler: @escaping () -> Void) {}
    open func finishWriting() async {}
    open func cancelWriting() {}
}

// Established by: AVAssetWriterDelegate - func assetWriter(_:didOutputSegmentData:segmentType:segmentReport:).
public protocol AVAssetWriterDelegate: AnyObject {
    func assetWriter(_ writer: AVAssetWriter, didOutputSegmentData segmentData: Data,
                     segmentType: AVAssetSegmentType, segmentReport: AVAssetSegmentReport?)
}

// Established by: AVAssetSegmentType - initialization = 1, separableSegment = 2.
public enum AVAssetSegmentType: Int {
    case initialization = 1
    case separable = 2
    public static let separableSegment = AVAssetSegmentType.separable
}

open class AVAssetSegmentReport: NSObject {}

// Established by: AVAssetWriterInput - init(mediaType:outputSettings:sourceFormatHint:),
// var isReadyForMoreMediaData: Bool { get }, var expectsMediaDataInRealTime: Bool { get set },
// func append(_ sampleBuffer: CMSampleBuffer) -> Bool, func markAsFinished(),
// var mediaTimeScale: CMTimeScale { get set }, var transform: CGAffineTransform { get set }.
open class AVAssetWriterInput: NSObject {
    public init(mediaType: AVMediaType, outputSettings: [String: Any]?,
                sourceFormatHint: CMFormatDescription? = nil) { super.init() }
    open var isReadyForMoreMediaData: Bool { false }
    open var expectsMediaDataInRealTime: Bool = false
    open var mediaTimeScale: CMTimeScale = 0
    open var transform: CGAffineTransform = .identity
    open func append(_ sampleBuffer: CMSampleBuffer) -> Bool { false }
    open func markAsFinished() {}
    open func requestMediaDataWhenReady(on queue: DispatchQueue, using block: @escaping () -> Void) {}
}

// Established by: AVAssetWriterInputPixelBufferAdaptor -
// init(assetWriterInput:sourcePixelBufferAttributes:), var pixelBufferPool: CVPixelBufferPool?,
// func append(_ pixelBuffer: CVPixelBuffer, withPresentationTime: CMTime) -> Bool.
open class AVAssetWriterInputPixelBufferAdaptor: NSObject {
    public init(assetWriterInput input: AVAssetWriterInput,
                sourcePixelBufferAttributes: [String: Any]? = nil) { super.init() }
    open var assetWriterInput: AVAssetWriterInput? { nil }
    open var pixelBufferPool: CVPixelBufferPool? { nil }
    open func append(_ pixelBuffer: CVPixelBuffer, withPresentationTime presentationTime: CMTime) -> Bool { false }
}

// MARK: - Image generation
// Established by: AVAssetImageGenerator - init(asset:), var appliesPreferredTrackTransform: Bool,
// var maximumSize: CGSize, var requestedTimeToleranceBefore/After: CMTime,
// func copyCGImage(at:actualTime:) throws -> CGImage.
open class AVAssetImageGenerator: NSObject {
    public init(asset: AVAsset) { super.init() }
    open var appliesPreferredTrackTransform: Bool = false
    open var maximumSize: CGSize = .zero
    open var requestedTimeToleranceBefore: CMTime = .zero
    open var requestedTimeToleranceAfter: CMTime = .zero
    open func copyCGImage(at requestedTime: CMTime,
                          actualTime: UnsafeMutablePointer<CMTime>?) throws -> CGImage {
        fatalError("shim: not compiled on Linux")
    }
}

// MARK: - Capture
// Established by: AVCaptureDevice - class func authorizationStatus(for:) -> AVAuthorizationStatus,
// class func requestAccess(for:completionHandler:), class func `default`(_:for:position:),
// class func `default`(for:), init?(uniqueID:), var uniqueID: String { get },
// var localizedName: String { get }, var activeFormat: Format { get }, var formats: [Format] { get },
// func lockForConfiguration() throws, func unlockForConfiguration(), class func showSystemUserInterface(_:),
// and the DeviceType / Position members the tree names.
open class AVCaptureDevice: NSObject {
    public struct DeviceType: Hashable, RawRepresentable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let builtInWideAngleCamera = DeviceType(rawValue: "AVCaptureDeviceTypeBuiltInWideAngleCamera")
        public static let builtInUltraWideCamera = DeviceType(rawValue: "AVCaptureDeviceTypeBuiltInUltraWideCamera")
        public static let builtInDualCamera = DeviceType(rawValue: "AVCaptureDeviceTypeBuiltInDualCamera")
        public static let external = DeviceType(rawValue: "AVCaptureDeviceTypeExternal")
        public static let continuityCamera = DeviceType(rawValue: "AVCaptureDeviceTypeContinuityCamera")
        public static let deskViewCamera = DeviceType(rawValue: "AVCaptureDeviceTypeDeskViewCamera")
        public static let microphone = DeviceType(rawValue: "AVCaptureDeviceTypeMicrophone")
    }
    public enum Position: Int {
        case unspecified = 0
        case back = 1
        case front = 2
    }
    public struct SystemUserInterface: Hashable, RawRepresentable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let videoEffects = SystemUserInterface(rawValue: "AVCaptureSystemUserInterfaceVideoEffects")
        public static let microphoneModes = SystemUserInterface(rawValue: "AVCaptureSystemUserInterfaceMicrophoneModes")
    }
    public enum CenterStageControlMode: Int {
        case user = 0
        case app = 1
        case cooperative = 2
    }

    open class func authorizationStatus(for mediaType: AVMediaType) -> AVAuthorizationStatus { .notDetermined }
    open class func requestAccess(for mediaType: AVMediaType,
                                  completionHandler handler: @escaping (Bool) -> Void) {}
    open class func `default`(_ deviceType: DeviceType, for mediaType: AVMediaType?,
                              position: Position) -> AVCaptureDevice? { nil }
    open class func `default`(for mediaType: AVMediaType) -> AVCaptureDevice? { nil }
    open class func showSystemUserInterface(_ systemUserInterface: SystemUserInterface) {}
    public init?(uniqueID: String) { super.init() }

    open var uniqueID: String { "" }
    open var localizedName: String { "" }
    open var modelID: String { "" }
    open var activeFormat: Format { Format() }
    open var formats: [Format] { [] }
    open var hasTorch: Bool { false }
    open var isTorchAvailable: Bool { false }
    open var isTorchActive: Bool { false }
    open var torchLevel: Float = 0
    open var activeVideoMinFrameDuration: CMTime = .zero
    open var activeVideoMaxFrameDuration: CMTime = .zero
    open var centerStageControlMode: CenterStageControlMode = .user
    open var isCenterStageEnabled: Bool { false }
    open func lockForConfiguration() throws {}
    open func unlockForConfiguration() {}
    open func setTorchModeOn(level: Float) throws {}
    open func performEffect(for reactionType: AVCaptureReactionType) {}

    // Established by: AVCaptureDevice.Format - var formatDescription: CMFormatDescription { get },
    // var videoFieldOfView: Float { get }, var videoSupportedFrameRateRanges: [FrameRateRange] { get }.
    open class Format: NSObject {
        open var formatDescription: CMFormatDescription { CMFormatDescription() }
        open var videoFieldOfView: Float { 0 }
        open var videoSupportedFrameRateRanges: [FrameRateRange] { [] }
    }
    open class FrameRateRange: NSObject {
        open var minFrameRate: Double { 0 }
        open var maxFrameRate: Double { 0 }
    }
    // Established by: AVCaptureDevice.DiscoverySession - init(deviceTypes:mediaType:position:),
    // var devices: [AVCaptureDevice] { get }.
    open class DiscoverySession: NSObject {
        public init(deviceTypes: [DeviceType], mediaType: AVMediaType?, position: Position) { super.init() }
        open var devices: [AVCaptureDevice] { [] }
    }
}

// Established by: AVCaptureReactionType - a struct of system reaction identifiers.
public struct AVCaptureReactionType: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let thumbsUp = AVCaptureReactionType(rawValue: "thumbsUp")
    public static let thumbsDown = AVCaptureReactionType(rawValue: "thumbsDown")
    public static let balloons = AVCaptureReactionType(rawValue: "balloons")
    public static let heart = AVCaptureReactionType(rawValue: "heart")
    public static let fireworks = AVCaptureReactionType(rawValue: "fireworks")
    public static let rain = AVCaptureReactionType(rawValue: "rain")
    public static let confetti = AVCaptureReactionType(rawValue: "confetti")
    public static let lasers = AVCaptureReactionType(rawValue: "lasers")
}

// Established by: AVCaptureSession - init(), var sessionPreset: Preset, func canAddInput(_:),
// func addInput(_:), func canAddOutput(_:), func addOutput(_:), func startRunning(), func stopRunning(),
// var isRunning: Bool, func beginConfiguration(), func commitConfiguration().
open class AVCaptureSession: NSObject {
    public struct Preset: Hashable, RawRepresentable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let high = Preset(rawValue: "AVCaptureSessionPresetHigh")
        public static let medium = Preset(rawValue: "AVCaptureSessionPresetMedium")
        public static let low = Preset(rawValue: "AVCaptureSessionPresetLow")
        public static let photo = Preset(rawValue: "AVCaptureSessionPresetPhoto")
        public static let vga640x480 = Preset(rawValue: "AVCaptureSessionPreset640x480")
        public static let hd1280x720 = Preset(rawValue: "AVCaptureSessionPreset1280x720")
        public static let hd1920x1080 = Preset(rawValue: "AVCaptureSessionPreset1920x1080")
    }
    public override init() { super.init() }
    open var sessionPreset: Preset = .high
    open var isRunning: Bool { false }
    open var connections: [AVCaptureConnection] { [] }
    open func canAddInput(_ input: AVCaptureInput) -> Bool { false }
    open func addInput(_ input: AVCaptureInput) {}
    open func canAddOutput(_ output: AVCaptureOutput) -> Bool { false }
    open func addOutput(_ output: AVCaptureOutput) {}
    open func removeInput(_ input: AVCaptureInput) {}
    open func removeOutput(_ output: AVCaptureOutput) {}
    open func startRunning() {}
    open func stopRunning() {}
    open func beginConfiguration() {}
    open func commitConfiguration() {}
}

open class AVCaptureInput: NSObject {}
open class AVCaptureOutput: NSObject {
    open var connections: [AVCaptureConnection] { [] }
}

// Established by: AVCaptureDeviceInput - init(device:) throws, var device: AVCaptureDevice { get }.
open class AVCaptureDeviceInput: AVCaptureInput {
    public init(device: AVCaptureDevice) throws { super.init() }
    open var device: AVCaptureDevice? { nil }
}

// Established by: AVCaptureConnection - var isVideoMirrored: Bool, var videoRotationAngle: CGFloat,
// var isEnabled: Bool.
open class AVCaptureConnection: NSObject {
    open var isVideoMirrored: Bool = false
    open var videoRotationAngle: CGFloat = 0
    open var isEnabled: Bool = true
}

// Established by: AVCaptureVideoDataOutput - init(), func setSampleBufferDelegate(_:queue:),
// var alwaysDiscardsLateVideoFrames: Bool, var videoSettings: [String : Any]!, var connection: AVCaptureConnection?.
open class AVCaptureVideoDataOutput: AVCaptureOutput {
    public override init() { super.init() }
    open var alwaysDiscardsLateVideoFrames: Bool = true
    open var videoSettings: [String: Any]? = nil
    open var connection: AVCaptureConnection? { nil }
    open func setSampleBufferDelegate(_ sampleBufferDelegate: AVCaptureVideoDataOutputSampleBufferDelegate?,
                                      queue sampleBufferCallbackQueue: DispatchQueue?) {}
}

// Established by: AVCaptureAudioDataOutput - init(), func setSampleBufferDelegate(_:queue:).
open class AVCaptureAudioDataOutput: AVCaptureOutput {
    public override init() { super.init() }
    open func setSampleBufferDelegate(_ sampleBufferDelegate: AVCaptureAudioDataOutputSampleBufferDelegate?,
                                      queue sampleBufferCallbackQueue: DispatchQueue?) {}
}

// Established by: AVCaptureVideoDataOutputSampleBufferDelegate and
// AVCaptureAudioDataOutputSampleBufferDelegate - the captureOutput(_:didOutput:from:) requirement.
public protocol AVCaptureVideoDataOutputSampleBufferDelegate: AnyObject {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection)
}
public protocol AVCaptureAudioDataOutputSampleBufferDelegate: AnyObject {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection)
}

// MARK: - HDR metadata
// Established by: AVMasteringDisplayMetadata and AVContentLightMetadata - the properties the export
// colour path reads and writes.
open class AVMasteringDisplayMetadata: NSObject {
    open var displayPrimaries: (CGPoint, CGPoint, CGPoint) { (.zero, .zero, .zero) }
    open var displayPrimariesGain: (CGPoint, CGPoint, CGPoint)? { nil }
    open var whitePoint: CGPoint { .zero }
    open var luminanceScale: Float = 0
}
open class AVContentLightMetadata: NSObject {
    open var maxCLL: Int = 0
    open var maxFALL: Int = 0
}

// MARK: - Settings keys
// Established by: AVVideoSettings.h and AVAudioSettings.h - CFString constants. The tree builds
// [String : Any] dictionaries from them.
public let AVVideoCodecKey: String = "AVVideoCodecKey"
public let AVVideoWidthKey: String = "AVVideoWidthKey"
public let AVVideoHeightKey: String = "AVVideoHeightKey"
public let AVVideoCompressionPropertiesKey: String = "AVVideoCompressionPropertiesKey"
public let AVVideoExpectedSourceFrameRateKey: String = "ExpectedFrameRate"
public let AVVideoMaxKeyFrameIntervalKey: String = "MaxKeyFrameInterval"
public let AVVideoAverageBitRateKey: String = "AverageBitRate"
public let AVVideoQualityKey: String = "AVVideoQualityKey"
public let AVVideoProfileLevelKey: String = "ProfileLevel"
public let AVVideoColorPropertiesKey: String = "ColorProperties"
public let AVVideoTransferFunctionKey: String = "TransferFunction"
public let AVVideoYCbCrMatrixKey: String = "YCbCrMatrix"
public let AVVideoColorPrimariesKey: String = "ColorPrimaries"
public let AVVideoAllowFrameReorderingKey: String = "AllowFrameReordering"
public let AVVideoColorPrimaries_ITU_R_709_2: String = "ITU_R_709_2"
public let AVVideoColorPrimaries_ITU_R_2020: String = "ITU_R_2020"
public let AVVideoTransferFunction_ITU_R_709_2: String = "ITU_R_709_2"
public let AVVideoTransferFunction_SMPTE_2084: String = "SMPTE_2084"
public let AVVideoTransferFunction_ITU_R_2100_HLG: String = "ITU_R_2100_HLG"
public let AVVideoYCbCrMatrix_ITU_R_709_2: String = "ITU_R_709_2"
public let AVVideoYCbCrMatrix_ITU_R_2020: String = "ITU_R_2020"
public let AVVideoProfileLevelH264HighAutoLevel: String = "H264_High_AutoLevel"
public let AVVideoProfileLevelH264BaselineAutoLevel: String = "H264_Baseline_AutoLevel"
public let AVSampleRateKey: String = "AVSampleRateKey"
public let AVNumberOfChannelsKey: String = "AVNumberOfChannelsKey"
public let AVFormatIDKey: String = "AVFormatIDKey"
public let AVEncoderBitRateKey: String = "AVEncoderBitRateKey"
public let AVLinearPCMBitDepthKey: String = "AVLinearPCMBitDepthKey"
public let AVLinearPCMIsFloatKey: String = "AVLinearPCMIsFloatKey"

// MARK: - Capture device state and session outputs
// Established by: AVCaptureDevice - isStudioLightActive, isPortraitEffectActive, isCenterStageActive,
// isAdjustingWhiteBalance, isAdjustingExposure, isSubjectAreaChangeMonitoringEnabled; and
// AVCaptureSession.outputs: [AVCaptureOutput] { get }.
public extension AVCaptureDevice {
    var isStudioLightActive: Bool { false }
    var isPortraitEffectActive: Bool { false }
    var isCenterStageActive: Bool { false }
    var isAdjustingWhiteBalance: Bool { false }
    var isAdjustingExposure: Bool { false }
    var isSubjectAreaChangeMonitoringEnabled: Bool { false }
    var isConnected: Bool { true }
    var isSuspended: Bool { false }
}

public extension AVCaptureSession {
    var outputs: [AVCaptureOutput] { [] }
    var inputs: [AVCaptureInput] { [] }
}

// Established by: AVAssetWriter - preferredOutputSegmentInterval: CMTime,
// outputFileTypeProfile: AVFileTypeProfile?, initialSegmentStartTime: CMTime (the fragmented-output
// settings the depth writer configures).
public struct AVFileTypeProfile: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let mpeg4AppleHLS = AVFileTypeProfile(rawValue: "com.apple.mpeg-4")
    public static let mpeg4CMAFCompliant = AVFileTypeProfile(rawValue: "com.apple.mpeg-4-cmaf")
}

public extension AVAssetWriter {
    var preferredOutputSegmentInterval: CMTime {
        get { .zero }
        set {}
    }
    var outputFileTypeProfile: AVFileTypeProfile? {
        get { nil }
        set {}
    }
    var initialSegmentStartTime: CMTime {
        get { .zero }
        set {}
    }
}
