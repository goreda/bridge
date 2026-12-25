// AudioUnit: the default-output sink's surface, declared with Apple's signatures.
//
// Established by: the app target's call sites for this surface (not named here: this file is public).
// :405 AudioComponentDescription(componentType:componentSubType:componentManufacturer:componentFlags:componentFlagsMask:),
// :414 AudioComponentInstanceNew(comp, &u) with `var u: AudioUnit?`,
// :429 AudioComponentInstanceDispose(unit), :459 AudioOutputUnitStop(unit),
// :553 AudioUnitSetProperty(unit, id, scope, element, &value, size),
// :557 AURenderCallbackStruct(inputProc:) with the six-argument C callback,
// :585 AudioOutputUnitStart(unit), and the `noErr` / `OSStatus` comparisons
// throughout. Types and constants follow AudioToolbox's public headers.
@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreVideo

public typealias OSStatus = Int32
public let noErr: OSStatus = 0

public typealias AudioUnit = OpaquePointer
public typealias AudioComponentInstance = AudioUnit
public typealias AudioComponent = OpaquePointer
public typealias AudioUnitPropertyID = UInt32
public typealias AudioUnitScope = UInt32
public typealias AudioUnitElement = UInt32
public typealias AudioUnitRenderActionFlags = UInt32
public typealias AudioFormatID = UInt32
public typealias AudioFormatFlags = UInt32
public typealias AudioUnitParameterID = UInt32
public typealias AudioUnitParameterValue = Float32

public struct AudioComponentDescription {
    public var componentType: OSType
    public var componentSubType: OSType
    public var componentManufacturer: OSType
    public var componentFlags: UInt32
    public var componentFlagsMask: UInt32
    public init(componentType: OSType, componentSubType: OSType, componentManufacturer: OSType,
                componentFlags: UInt32, componentFlagsMask: UInt32) {
        self.componentType = componentType
        self.componentSubType = componentSubType
        self.componentManufacturer = componentManufacturer
        self.componentFlags = componentFlags
        self.componentFlagsMask = componentFlagsMask
    }
}

public struct AudioBuffer {
    public var mNumberChannels: UInt32
    public var mDataByteSize: UInt32
    public var mData: UnsafeMutableRawPointer?
    public init(mNumberChannels: UInt32, mDataByteSize: UInt32, mData: UnsafeMutableRawPointer?) {
        self.mNumberChannels = mNumberChannels
        self.mDataByteSize = mDataByteSize
        self.mData = mData
    }
}

public struct AudioBufferList {
    public var mNumberBuffers: UInt32
    public var mBuffers: AudioBuffer
    public init(mNumberBuffers: UInt32, mBuffers: AudioBuffer) {
        self.mNumberBuffers = mNumberBuffers
        self.mBuffers = mBuffers
    }
}

public struct AudioStreamBasicDescription {
    public var mSampleRate: Float64
    public var mFormatID: AudioFormatID
    public var mFormatFlags: AudioFormatFlags
    public var mBytesPerPacket: UInt32
    public var mFramesPerPacket: UInt32
    public var mBytesPerFrame: UInt32
    public var mChannelsPerFrame: UInt32
    public var mBitsPerChannel: UInt32
    public var mReserved: UInt32
    public init(mSampleRate: Float64, mFormatID: AudioFormatID, mFormatFlags: AudioFormatFlags,
                mBytesPerPacket: UInt32, mFramesPerPacket: UInt32, mBytesPerFrame: UInt32,
                mChannelsPerFrame: UInt32, mBitsPerChannel: UInt32, mReserved: UInt32) {
        self.mSampleRate = mSampleRate; self.mFormatID = mFormatID; self.mFormatFlags = mFormatFlags
        self.mBytesPerPacket = mBytesPerPacket; self.mFramesPerPacket = mFramesPerPacket
        self.mBytesPerFrame = mBytesPerFrame; self.mChannelsPerFrame = mChannelsPerFrame
        self.mBitsPerChannel = mBitsPerChannel; self.mReserved = mReserved
    }
}

public struct AudioTimeStamp {
    public var mSampleTime: Float64 = 0
    public var mHostTime: UInt64 = 0
    public var mRateScalar: Float64 = 0
    public var mWordClockTime: UInt64 = 0
    public var mFlags: UInt32 = 0
    public var mReserved: UInt32 = 0
    public init() {}
}

// On macOS this is a @convention(c) function pointer. A C convention cannot be
// declared over structs that exist only in this stub (the frontend requires
// Objective-C representability), so the convention attribute is dropped here and
// the parameter list is kept exact. Recorded limitation: a capturing closure
// passed where macOS demands a C function pointer would be accepted here.
public typealias AURenderCallback = (UnsafeMutableRawPointer,
                                                    UnsafeMutablePointer<AudioUnitRenderActionFlags>,
                                                    UnsafePointer<AudioTimeStamp>,
                                                    UInt32, UInt32,
                                                    UnsafeMutablePointer<AudioBufferList>?) -> OSStatus

public struct AURenderCallbackStruct {
    public var inputProc: AURenderCallback?
    public var inputProcRefCon: UnsafeMutableRawPointer?
    public init(inputProc: AURenderCallback?, inputProcRefCon: UnsafeMutableRawPointer?) {
        self.inputProc = inputProc
        self.inputProcRefCon = inputProcRefCon
    }
}

public func AudioComponentFindNext(_ inComponentToCompare: AudioComponent?,
                                   _ inDesc: UnsafePointer<AudioComponentDescription>) -> AudioComponent? { nil }
public func AudioComponentInstanceNew(_ inComponent: AudioComponent,
                                      _ outInstance: UnsafeMutablePointer<AudioUnit?>) -> OSStatus { 0 }
public func AudioComponentInstanceDispose(_ inInstance: AudioUnit) -> OSStatus { 0 }
public func AudioUnitInitialize(_ inUnit: AudioUnit) -> OSStatus { 0 }
public func AudioUnitUninitialize(_ inUnit: AudioUnit) -> OSStatus { 0 }
public func AudioUnitSetProperty(_ inUnit: AudioUnit, _ inID: AudioUnitPropertyID, _ inScope: AudioUnitScope,
                                 _ inElement: AudioUnitElement, _ inData: UnsafeRawPointer?,
                                 _ inDataSize: UInt32) -> OSStatus { 0 }
public func AudioUnitGetProperty(_ inUnit: AudioUnit, _ inID: AudioUnitPropertyID, _ inScope: AudioUnitScope,
                                 _ inElement: AudioUnitElement, _ outData: UnsafeMutableRawPointer?,
                                 _ ioDataSize: UnsafeMutablePointer<UInt32>) -> OSStatus { 0 }
public func AudioUnitRender(_ inUnit: AudioUnit, _ ioActionFlags: UnsafeMutablePointer<AudioUnitRenderActionFlags>,
                            _ inTimeStamp: UnsafePointer<AudioTimeStamp>, _ inOutputBusNumber: UInt32,
                            _ inNumberFrames: UInt32, _ ioData: UnsafeMutablePointer<AudioBufferList>) -> OSStatus { 0 }
public func AudioUnitSetParameter(_ inUnit: AudioUnit, _ inID: AudioUnitParameterID, _ inScope: AudioUnitScope,
                                  _ inElement: AudioUnitElement, _ inValue: AudioUnitParameterValue,
                                  _ inBufferOffsetInFrames: UInt32) -> OSStatus { 0 }
public func AudioUnitGetParameter(_ inUnit: AudioUnit, _ inID: AudioUnitParameterID, _ inScope: AudioUnitScope,
                                  _ inElement: AudioUnitElement,
                                  _ outValue: UnsafeMutablePointer<AudioUnitParameterValue>) -> OSStatus { 0 }
public func AudioOutputUnitStart(_ ci: AudioUnit) -> OSStatus { 0 }
public func AudioOutputUnitStop(_ ci: AudioUnit) -> OSStatus { 0 }

public let kAudioUnitType_Output: OSType = 0x61756F75            // 'auou'
public let kAudioUnitSubType_DefaultOutput: OSType = 0x64656620  // 'def '
public let kAudioUnitSubType_HALOutput: OSType = 0x68616C6F      // 'halo'
public let kHALOutputParam_Volume: AudioUnitParameterID = 14
public let kAudioUnitManufacturer_Apple: OSType = 0x6170706C     // 'appl'
public let kAudioUnitProperty_StreamFormat: AudioUnitPropertyID = 8
public let kAudioUnitProperty_SetRenderCallback: AudioUnitPropertyID = 23
public let kAudioUnitProperty_MaximumFramesPerSlice: AudioUnitPropertyID = 13
public let kAudioOutputUnitProperty_CurrentDevice: AudioUnitPropertyID = 2000
public let kAudioOutputUnitProperty_EnableIO: AudioUnitPropertyID = 2003
public let kAudioUnitScope_Global: AudioUnitScope = 0
public let kAudioUnitScope_Input: AudioUnitScope = 1
public let kAudioUnitScope_Output: AudioUnitScope = 2
public let kAudioFormatLinearPCM: AudioFormatID = 0x6C70636D    // 'lpcm'
public let kAudioFormatFlagIsFloat: AudioFormatFlags = 1
public let kAudioFormatFlagIsSignedInteger: AudioFormatFlags = 4
public let kAudioFormatFlagIsPacked: AudioFormatFlags = 8
public let kAudioFormatFlagsNativeEndian: AudioFormatFlags = 0
