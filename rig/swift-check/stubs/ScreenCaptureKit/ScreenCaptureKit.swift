// ScreenCaptureKit: only the stream surface used by WindowRecorder.swift.
//
// This is a typecheck shim, not a capture implementation. Runtime entry points fail closed rather
// than fabricating shareable content, frames, or stream state.

@_exported import Foundation
import CoreGraphics
import CoreMedia
import CoreVideo
import Darwin

@inline(never)
private func unavailable(_ member: StaticString = #function) -> Never {
    fatalError("ScreenCaptureKit typecheck shim has no runtime implementation: \(member)")
}

public enum SCStreamOutputType: Int {
    case screen
    case audio
    case microphone
}

public enum SCFrameStatus: Int {
    case complete
    case idle
    case blank
    case started
    case suspended
    case stopped
}

public struct SCStreamFrameInfo: RawRepresentable, Hashable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static var status: SCStreamFrameInfo { unavailable() }
}

open class SCWindow: NSObject {}

open class SCDisplay: NSObject {
    open var displayID: CGDirectDisplayID { unavailable() }
    open var frame: CGRect { unavailable() }
    open var width: Int { unavailable() }
    open var height: Int { unavailable() }
}

open class SCRunningApplication: NSObject {
    open var processID: pid_t { unavailable() }
    open var bundleIdentifier: String { unavailable() }
    open var applicationName: String { unavailable() }
}

open class SCShareableContent: NSObject {
    open var windows: [SCWindow] { unavailable() }
    open var displays: [SCDisplay] { unavailable() }
    open var applications: [SCRunningApplication] { unavailable() }

    public class func getExcludingDesktopWindows(
        _ excludeDesktopWindows: Bool,
        onScreenWindowsOnly: Bool,
        completionHandler: @escaping (SCShareableContent?, Error?) -> Void
    ) {
        unavailable()
    }
}

open class SCContentFilter: NSObject {
    public init(display: SCDisplay, including applications: [SCRunningApplication],
                exceptingWindows: [SCWindow]) {
        unavailable()
    }
}

open class SCStreamConfiguration: NSObject {
    open var sourceRect: CGRect {
        get { unavailable() }
        set { unavailable() }
    }
    open var width: Int {
        get { unavailable() }
        set { unavailable() }
    }
    open var height: Int {
        get { unavailable() }
        set { unavailable() }
    }
    open var minimumFrameInterval: CMTime {
        get { unavailable() }
        set { unavailable() }
    }
    open var pixelFormat: OSType {
        get { unavailable() }
        set { unavailable() }
    }
    open var showsCursor: Bool {
        get { unavailable() }
        set { unavailable() }
    }
    open var queueDepth: Int {
        get { unavailable() }
        set { unavailable() }
    }
    open var capturesAudio: Bool {
        get { unavailable() }
        set { unavailable() }
    }
    open var sampleRate: Int {
        get { unavailable() }
        set { unavailable() }
    }
    open var channelCount: Int {
        get { unavailable() }
        set { unavailable() }
    }
    open var excludesCurrentProcessAudio: Bool {
        get { unavailable() }
        set { unavailable() }
    }
    open var captureMicrophone: Bool {
        get { unavailable() }
        set { unavailable() }
    }
}

public protocol SCStreamOutput: NSObjectProtocol {
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
                of type: SCStreamOutputType)
}

// Apple's delegate callback is an Objective-C optional requirement. Swift's Linux frontend cannot
// express Objective-C optional protocol requirements, so this shim models the callback as required.
public protocol SCStreamDelegate: NSObjectProtocol {
    func stream(_ stream: SCStream, didStopWithError error: Error)
}

open class SCStream: NSObject {
    public init(filter: SCContentFilter, configuration: SCStreamConfiguration,
                delegate: SCStreamDelegate?) {
        unavailable()
    }

    open func addStreamOutput(_ output: SCStreamOutput, type: SCStreamOutputType,
                              sampleHandlerQueue: DispatchQueue?) throws {
        unavailable()
    }
    open func startCapture(completionHandler: ((Error?) -> Void)? = nil) {
        unavailable()
    }
    open func stopCapture(completionHandler: ((Error?) -> Void)? = nil) {
        unavailable()
    }
    open func updateConfiguration(_ configuration: SCStreamConfiguration,
                                  completionHandler: ((Error?) -> Void)? = nil) {
        unavailable()
    }
}
