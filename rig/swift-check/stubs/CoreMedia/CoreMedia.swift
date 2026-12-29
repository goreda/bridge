// CoreMedia: CMTime and the sample-buffer / format-description surface the camera capture path, the
// export encoders and the readers use.
//
// SOURCE OF EVERY SIGNATURE: CoreMedia's documented C API (CMTime.h, CMSampleBuffer.h,
// CMFormatDescription.h) with its declared parameter order and types. The tree's call sites are the
// check. Bodies are empty or return zero: no media is decoded here.
//
// This proves signatures and types, not what CoreMedia does with a buffer.

@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics
@_exported import CoreVideo

// MARK: - Time
// Established by: CMTime.h - CMTime is a struct { CMTimeValue value; CMTimeScale timescale;
// CMTimeFlags flags; CMTimeEpoch epoch; }.
public typealias CMTimeValue = Int64
public typealias CMTimeScale = Int32
public typealias CMTimeEpoch = Int64

public struct CMTimeFlags: OptionSet, Hashable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let valid = CMTimeFlags(rawValue: 1 << 0)
    public static let hasBeenRounded = CMTimeFlags(rawValue: 1 << 1)
    public static let positiveInfinity = CMTimeFlags(rawValue: 1 << 2)
    public static let negativeInfinity = CMTimeFlags(rawValue: 1 << 3)
    public static let indefinite = CMTimeFlags(rawValue: 1 << 4)
    public static let impliedValueFlags = CMTimeFlags(rawValue: 1 << 5)
}

public struct CMTime: Hashable {
    /// Established by: CMTime.init(seconds:preferredTimescale:) - Core Media documents this initializer.
    public init(seconds: Double, preferredTimescale: CMTimeScale) {
        self.init(value: CMTimeValue((seconds * Double(preferredTimescale)).rounded()), timescale: preferredTimescale)
    }

    public var value: CMTimeValue
    public var timescale: CMTimeScale
    public var flags: CMTimeFlags
    public var epoch: CMTimeEpoch
    public init(value: CMTimeValue, timescale: CMTimeScale, flags: CMTimeFlags = .valid, epoch: CMTimeEpoch = 0) {
        self.value = value; self.timescale = timescale; self.flags = flags; self.epoch = epoch
    }
    public init() { self.init(value: 0, timescale: 0, flags: [], epoch: 0) }
    public static let zero = CMTime(value: 0, timescale: 1)
    public static let invalid = CMTime(value: 0, timescale: 0, flags: [])
    public static let indefinite = CMTime(value: 0, timescale: 0, flags: .indefinite)
    public static let positiveInfinity = CMTime(value: 0, timescale: 0, flags: .positiveInfinity)
    public static let negativeInfinity = CMTime(value: 0, timescale: 0, flags: .negativeInfinity)
}

public let kCMTimeZero = CMTime.zero
public let kCMTimeInvalid = CMTime.invalid
public let kCMTimeIndefinite = CMTime.indefinite

// Established by: CMTime.h
public func CMTimeMake(_ value: Int64, _ timescale: Int32) -> CMTime { CMTime(value: value, timescale: timescale) }
public func CMTimeMakeWithSeconds(_ seconds: Double, preferredTimescale: Int32) -> CMTime { CMTime.zero }
public func CMTimeGetSeconds(_ time: CMTime) -> Double { 0 }
public func CMTimeCompare(_ time1: CMTime, _ time2: CMTime) -> Int32 { 0 }
public func CMTimeAdd(_ lhs: CMTime, _ rhs: CMTime) -> CMTime { .zero }
public func CMTimeSubtract(_ lhs: CMTime, _ rhs: CMTime) -> CMTime { .zero }
public func CMTimeMultiply(_ time: CMTime, multiplier: Int32) -> CMTime { .zero }
public func CMTimeMultiplyByFloat64(_ time: CMTime, multiplier: Double) -> CMTime { .zero }
public func CMTimeConvertScale(_ time: CMTime, timescale: Int32, method: CMTimeRoundingMethod) -> CMTime { .zero }
public func CMTimeIsValid(_ time: CMTime) -> Bool { false }
public func CMTimeIsIndefinite(_ time: CMTime) -> Bool { false }

// Established by: CMTime.h - CMTimeRoundingMethod: roundHalfAwayFromZero = 1, roundTowardZero = 2, ...
public enum CMTimeRoundingMethod: UInt32 {
    case roundHalfAwayFromZero = 1
    case roundTowardZero = 2
    case roundAwayFromZero = 3
    case quickTime = 4
    case roundTowardPositiveInfinity = 5
    case roundTowardNegativeInfinity = 6
}

// Established by: CMTime.h - CMTimeRange is a struct { CMTime start; CMTime duration; }.
public struct CMTimeRange: Hashable {
    public var start: CMTime
    public var duration: CMTime
    public init(start: CMTime, duration: CMTime) { self.start = start; self.duration = duration }
    public static let zero = CMTimeRange(start: .zero, duration: .zero)
}
public func CMTimeRangeMake(start: CMTime, duration: CMTime) -> CMTimeRange { CMTimeRange(start: start, duration: duration) }
public func CMTimeRangeGetEnd(_ range: CMTimeRange) -> CMTime { .zero }

// MARK: - Format descriptions
// Established by: CMFormatDescription.h - CMFormatDescriptionGetMediaSubType, GetMediaType,
// GetExtensions, and CMVideoFormatDescriptionGetDimensions -> CMVideoDimensions { int32 width; int32 height; }.
public struct CMVideoDimensions: Hashable {
    public var width: Int32
    public var height: Int32
    public init(width: Int32, height: Int32) { self.width = width; self.height = height }
}

open class CMFormatDescription: NSObject {
    public override init() { super.init() }
}
public func CMFormatDescriptionGetMediaSubType(_ desc: CMFormatDescription) -> FourCharCode { 0 }
public func CMFormatDescriptionGetMediaType(_ desc: CMFormatDescription) -> CMMediaType { 0 }
public func CMFormatDescriptionGetExtensions(_ desc: CMFormatDescription) -> CFDictionary? { nil }
public func CMVideoFormatDescriptionGetDimensions(_ videoDesc: CMFormatDescription) -> CMVideoDimensions {
    CMVideoDimensions(width: 0, height: 0)
}
public func CMCopyDictionaryOfAttachments(allocator: CFAllocator?, target: CMFormatDescription?,
                                          attachmentMode: CMAttachmentMode) -> CFDictionary? { nil }

public typealias FourCharCode = UInt32
public typealias CMMediaType = UInt32
public typealias CMAttachmentMode = UInt32
public let kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms: CFString = CFStringCreateWithCString(nil, "SampleDescriptionExtensionAtoms", 0x08000100)!

// MARK: - Sample buffers
// Established by: CMSampleBuffer.h
open class CMSampleBuffer: NSObject {
    public override init() { super.init() }
}
public func CMSampleBufferGetPresentationTimeStamp(_ sbuf: CMSampleBuffer) -> CMTime { .zero }
public func CMSampleBufferGetDecodeTimeStamp(_ sbuf: CMSampleBuffer) -> CMTime { .zero }
public func CMSampleBufferGetDuration(_ sbuf: CMSampleBuffer) -> CMTime { .zero }
public func CMSampleBufferGetOutputPresentationTimeStamp(_ sbuf: CMSampleBuffer) -> CMTime { .zero }
public func CMSampleBufferGetImageBuffer(_ sbuf: CMSampleBuffer) -> CVImageBuffer? { nil }
public func CMSampleBufferGetNumSamples(_ sbuf: CMSampleBuffer) -> CMItemCount { 0 }
public func CMSampleBufferGetSampleSize(_ sbuf: CMSampleBuffer, at index: CMItemIndex) -> Int { 0 }
public func CMSampleBufferGetTotalSampleSize(_ sbuf: CMSampleBuffer) -> Int { 0 }
public func CMSampleBufferIsValid(_ sbuf: CMSampleBuffer) -> Bool { false }
public func CMSampleBufferDataIsReady(_ sbuf: CMSampleBuffer) -> Bool { false }
public func CMSampleBufferGetFormatDescription(_ sbuf: CMSampleBuffer) -> CMFormatDescription? { nil }
public func CMSampleBufferGetSampleAttachmentsArray(_ sbuf: CMSampleBuffer,
                                                    createIfNecessary: Bool) -> CFArray? { nil }

public typealias CMItemCount = Int
public typealias CMItemIndex = Int
public typealias CVImageBuffer = CVPixelBuffer

// Established by: CMTime.seconds - Core Media documents `var seconds: Double { get }`, the value divided
// by the timescale. It has to return a Double, or arithmetic on it measures nothing.
public extension CMTime {
    var seconds: Double { timescale == 0 ? 0 : Double(value) / Double(timescale) }
}
