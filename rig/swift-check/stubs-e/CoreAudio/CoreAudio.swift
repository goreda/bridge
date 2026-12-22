// CoreAudio: the device-enumeration surface AudioUnitSink.swift uses.
//
// Established by: the app target's call sites for this surface (not named here: this file is public).
// AudioObjectGetPropertyData / AudioObjectGetPropertyDataSize with an
// AudioObjectPropertyAddress, AudioObjectRemovePropertyListenerBlock with an
// AudioObjectPropertyListenerBlock, kAudioObjectSystemObject,
// kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain and
// kAudioHardwarePropertyDevices. Signatures follow CoreAudio's public headers.
@_exported import Foundation
@_exported import AudioUnit

public typealias AudioObjectID = UInt32
public typealias AudioDeviceID = AudioObjectID
public typealias AudioStreamID = AudioObjectID
public typealias AudioObjectPropertySelector = OSType
public typealias AudioObjectPropertyScope = OSType
public typealias AudioObjectPropertyElement = OSType

public struct AudioObjectPropertyAddress {
    public var mSelector: AudioObjectPropertySelector
    public var mScope: AudioObjectPropertyScope
    public var mElement: AudioObjectPropertyElement
    public init(mSelector: AudioObjectPropertySelector, mScope: AudioObjectPropertyScope,
                mElement: AudioObjectPropertyElement) {
        self.mSelector = mSelector; self.mScope = mScope; self.mElement = mElement
    }
}

public typealias AudioObjectPropertyListenerBlock = (UInt32, UnsafePointer<AudioObjectPropertyAddress>) -> Void

public func AudioObjectGetPropertyData(_ inObjectID: AudioObjectID,
                                       _ inAddress: UnsafePointer<AudioObjectPropertyAddress>,
                                       _ inQualifierDataSize: UInt32, _ inQualifierData: UnsafeRawPointer?,
                                       _ ioDataSize: UnsafeMutablePointer<UInt32>,
                                       _ outData: UnsafeMutableRawPointer) -> OSStatus { 0 }
public func AudioObjectGetPropertyDataSize(_ inObjectID: AudioObjectID,
                                           _ inAddress: UnsafePointer<AudioObjectPropertyAddress>,
                                           _ inQualifierDataSize: UInt32, _ inQualifierData: UnsafeRawPointer?,
                                           _ outDataSize: UnsafeMutablePointer<UInt32>) -> OSStatus { 0 }
public func AudioObjectAddPropertyListenerBlock(_ inObjectID: AudioObjectID,
                                                _ inAddress: UnsafePointer<AudioObjectPropertyAddress>,
                                                _ inDispatchQueue: DispatchQueue?,
                                                _ inListener: @escaping AudioObjectPropertyListenerBlock) -> OSStatus { 0 }
public func AudioObjectRemovePropertyListenerBlock(_ inObjectID: AudioObjectID,
                                                   _ inAddress: UnsafePointer<AudioObjectPropertyAddress>,
                                                   _ inDispatchQueue: DispatchQueue?,
                                                   _ inListener: @escaping AudioObjectPropertyListenerBlock) -> OSStatus { 0 }

public let kAudioObjectSystemObject: AudioObjectID = 1
public let kAudioObjectPropertyScopeGlobal: AudioObjectPropertyScope = 0x676C6F62   // 'glob'
public let kAudioObjectPropertyElementMain: AudioObjectPropertyElement = 0
public let kAudioHardwarePropertyDevices: AudioObjectPropertySelector = 0x64657623  // 'dev#'
public let kAudioObjectPropertyScopeOutput: AudioObjectPropertyScope = 0x6F757470   // 'outp'
public let kAudioObjectPropertyScopeInput: AudioObjectPropertyScope = 0x696E7074    // 'inpt'
public let kAudioObjectPropertyName: AudioObjectPropertySelector = 0x6C6E616D      // 'lnam'
public let kAudioObjectPropertyManufacturer: AudioObjectPropertySelector = 0x6D6E6663 // 'mnfc'
public let kAudioDevicePropertyStreams: AudioObjectPropertySelector = 0x73746D23   // 'stm#'
public let kAudioDevicePropertyStreamConfiguration: AudioObjectPropertySelector = 0x736C6179 // 'slay'
public let kAudioDevicePropertyTransportType: AudioObjectPropertySelector = 0x7472616E // 'tran'
public let kAudioDevicePropertyNominalSampleRate: AudioObjectPropertySelector = 0x6E737274 // 'nsrt'
public let kAudioDevicePropertyBufferFrameSize: AudioObjectPropertySelector = 0x6673697A // 'fsiz'
public let kAudioHardwarePropertyDefaultOutputDevice: AudioObjectPropertySelector = 0x644F7574 // 'dOut'
public let kAudioDevicePropertyDeviceIsAlive: AudioObjectPropertySelector = 0x6C697665  // 'live'
public let kAudioDevicePropertyDeviceUID: AudioObjectPropertySelector = 0x75696420  // 'uid '

// MARK: - Property and format constants the capture path names
// Established by: AudioHardware.h / AudioHardwareBase.h / CoreAudioTypes.h - the four-character property
// selectors and the format flags. The tree passes them to AudioObjectGetPropertyData and the tap API.
public let kAudioObjectPropertyElementMaster: AudioObjectPropertyElement = 0
public let kAudioObjectUnknown: AudioObjectID = 0
public let kAudioHardwarePropertyDefaultSystemOutputDevice: AudioObjectPropertySelector = 0x64736F75  // 'dsou'
public let kAudioHardwarePropertyTranslatePIDToProcessObject: AudioObjectPropertySelector = 0x69643270 // 'id2p'
public let kAudioTapPropertyFormat: AudioObjectPropertySelector = 0x7466706D                     // 'tfpm'
public let kAudioTapPropertyUID: AudioObjectPropertySelector = 0x74756964                        // 'tuid'
public let kAudioAggregateDeviceUIDKey = "uid"
public let kAudioAggregateDeviceNameKey = "name"
public let kAudioAggregateDeviceTapListKey = "taps"
public let kAudioAggregateDeviceTapAutoStartKey = "tapautostart"
public let kAudioAggregateDeviceSubDeviceListKey = "subdevices"
public let kAudioSubTapUIDKey = "uid"
public let kAudioSubTapDriftCompensationKey = "drift"
public let kAudioSubDeviceUIDKey = "uid"
public let kAudioFormatFlagIsNonInterleaved: AudioFormatFlags = 1 << 5
public let kAudioFormatMPEG: AudioFormatID = 0x6D706567

// Established by: CoreAudioTypes.h - the format IDs and flags the capture path names.
public let kAudioFormatMPEG4AAC: AudioFormatID = 0x61616320      // 'aac '
public let kAudioFormatMPEG4AAC_HE: AudioFormatID = 0x61616368   // 'aach'
public let kAudioFormatFlagsNativeFloatPacked: AudioFormatFlags = (1 << 0) | (1 << 3)
