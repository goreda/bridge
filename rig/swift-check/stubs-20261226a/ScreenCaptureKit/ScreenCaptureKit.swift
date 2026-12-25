// ScreenCaptureKit: the stream, filter and shareable-content surface Camera/WindowRecorder.swift uses.
//
// SOURCE OF EVERY SIGNATURE: ScreenCaptureKit's documented Swift API (SCShareableContent, SCContentFilter,
// SCStreamConfiguration, SCStream, SCStreamOutput, SCStreamOutputType, SCStreamFrameInfo). The tree's call
// sites are the check. Bodies are empty or call the completion handler with an error: nothing is captured.
//
// This proves signatures and types, not what ScreenCaptureKit captures.

@_exported import Foundation
@_exported import CoreMedia
@_exported import CoreVideo
@_exported import CoreGraphics
@_exported import AppKit

// MARK: - Shareable content
// Established by: SCShareableContent - class func getExcludingDesktopWindows(_:onScreenWindowsOnly:completionHandler:),
// var displays: [SCDisplay], var windows: [SCWindow], var applications: [SCRunningApplication].
open class SCDisplay: NSObject {
    open var displayID: CGDirectDisplayID { 0 }
    open var width: Int { 0 }
    open var height: Int { 0 }
    open var frame: CGRect { .zero }
}

open class SCWindow: NSObject {
    open var windowID: CGWindowID { 0 }
    open var title: String? { nil }
    open var owningApplication: SCRunningApplication? { nil }
    open var frame: CGRect { .zero }
}

open class SCRunningApplication: NSObject {
    open var bundleIdentifier: String { "" }
    open var applicationName: String { "" }
    open var processID: pid_t { 0 }
}

open class SCShareableContent: NSObject {
    open var displays: [SCDisplay] { [] }
    open var windows: [SCWindow] { [] }
    open var applications: [SCRunningApplication] { [] }
    open class func getExcludingDesktopWindows(_ excludeDesktopWindows: Bool, onScreenWindowsOnly: Bool,
                                               completionHandler: @escaping (SCShareableContent?, Error?) -> Void) {}
    open class func excludingDesktopWindows(_ excludeDesktopWindows: Bool,
                                            onScreenWindowsOnly: Bool) async throws -> SCShareableContent {
        fatalError("shim: not compiled on Linux")
    }
}

// MARK: - Content filter
// Established by: SCContentFilter - init(display:including:exceptingWindows:) and
// init(desktopIndependentWindow:).
open class SCContentFilter: NSObject {
    public init(display: SCDisplay, including applications: [SCRunningApplication],
                exceptingWindows: [SCWindow]) { super.init() }
    public init(display: SCDisplay, excludingWindows: [SCWindow]) { super.init() }
    public init(desktopIndependentWindow window: SCWindow) { super.init() }
}

// MARK: - Configuration
// Established by: SCStreamConfiguration - width, height, minimumFrameInterval: CMTime, pixelFormat: OSType,
// showsCursor, capturesAudio, capturesMicrophone, microphoneCaptureDeviceID, sampleRate, channelCount,
// queueDepth, scalesToFit, colorSpaceName, sourceRect, destinationRect, excludesCurrentProcessAudio.
open class SCStreamConfiguration: NSObject {
    public override init() { super.init() }
    // Established by: SCStreamConfiguration.captureMicrophone (macOS 15+).
    open var captureMicrophone: Bool = false
    open var width: Int = 0
    open var height: Int = 0
    open var minimumFrameInterval: CMTime = .zero
    open var pixelFormat: OSType = 0
    open var showsCursor: Bool = true
    open var capturesAudio: Bool = false
    open var capturesMicrophone: Bool = false
    open var microphoneCaptureDeviceID: String?
    open var sampleRate: Int = 48000
    open var channelCount: Int = 2
    open var queueDepth: Int = 3
    open var scalesToFit: Bool = true
    open var colorSpaceName: CFString = CFStringCreateWithCString(nil, "", 0x08000100)!
    open var sourceRect: CGRect = .zero
    open var destinationRect: CGRect = .zero
    open var excludesCurrentProcessAudio: Bool = false
}

// MARK: - Stream
// Established by: SCStream - init(filter:configuration:delegate:), func addStreamOutput(_:type:sampleHandlerQueue:) throws,
// func removeStreamOutput(_:type:) throws, func startCapture(completionHandler:), func stopCapture(completionHandler:),
// and the async forms startCapture() / stopCapture().
open class SCStream: NSObject {
    public init(filter: SCContentFilter, configuration: SCStreamConfiguration, delegate: SCStreamDelegate?) {
        super.init()
    }
    open func addStreamOutput(_ output: SCStreamOutput, type: SCStreamOutputType,
                              sampleHandlerQueue: DispatchQueue?) throws {}
    open func removeStreamOutput(_ output: SCStreamOutput, type: SCStreamOutputType) throws {}
    // Established by: SCStream.updateConfiguration(_:completionHandler:) - the window recorder
    // retargets the source rectangle when the host window moves.
    open func updateConfiguration(_ configuration: SCStreamConfiguration,
                                  completionHandler: ((Error?) -> Void)? = nil) {}
    open func startCapture(completionHandler: @escaping (Error?) -> Void) {}
    open func stopCapture(completionHandler: @escaping (Error?) -> Void) {}
    open func startCapture() async throws {}
    open func stopCapture() async throws {}
    open var configuration: SCStreamConfiguration { SCStreamConfiguration() }
}

// Established by: SCStreamDelegate - func stream(_:didStopWithError:).
public protocol SCStreamDelegate: AnyObject {
    func stream(_ stream: SCStream, didStopWithError error: Error)
}
public extension SCStreamDelegate {
    func stream(_ stream: SCStream, didStopWithError error: Error) {}
}

// Established by: SCStreamOutput - func stream(_:didOutputSampleBuffer:of:).
public protocol SCStreamOutput: AnyObject {
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
                of type: SCStreamOutputType)
}

// Established by: SCStreamOutputType - screen = 0, audio = 1, microphone = 2.
public enum SCStreamOutputType: Int {
    case screen = 0
    case audio = 1
    case microphone = 2
}

// Established by: SCStreamFrameInfo - a struct over a raw attachment key; the sample-buffer attachments
// dictionary is keyed by it. The tree reads .status.
public struct SCStreamFrameInfo: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let status = SCStreamFrameInfo(rawValue: "SCStreamFrameInfoStatus")
    public static let displayTime = SCStreamFrameInfo(rawValue: "SCStreamFrameInfoDisplayTime")
    public static let scaleFactor = SCStreamFrameInfo(rawValue: "SCStreamFrameInfoScaleFactor")
    public static let contentRect = SCStreamFrameInfo(rawValue: "SCStreamFrameInfoContentRect")
    public static let boundingRect = SCStreamFrameInfo(rawValue: "SCStreamFrameInfoBoundingRect")
}

// Established by: SCFrameStatus - complete = 0, idle, blank, suspended, started, stopped.
public enum SCFrameStatus: Int {
    case complete = 0
    case idle = 1
    case blank = 2
    case suspended = 3
    case started = 4
    case stopped = 5
}
