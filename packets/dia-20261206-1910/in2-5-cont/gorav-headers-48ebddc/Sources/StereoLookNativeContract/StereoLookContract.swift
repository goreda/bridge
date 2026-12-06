import Foundation

// StereoLookNativeContract (lane: stereo/photon; architecture facade r1):
// the PUBLIC value-type contract of the native stereo-look host-input seam,
// published as a library product so the app target consumes these types
// through a declared product dependency instead of importing GorAVPlaybackCore
// internals (owner RTF 2dd findings: edge:GorAVPlaybackCore and
// gorav-internal:GorAVPlaybackCore on StereoLookNativeInputOwner.swift and
// StereoLookNativeIntentAdapter.swift). Pure value types and Foundation only;
// this module depends on NO gorav-internal module. The NativeStereoAdmission
// SPI (restricted-admission construction and epoch restamp) is preserved on
// the same declarations, unchanged: the facade publishes the contract; it
// does not widen who may construct or restamp a capability, and no algorithm,
// tune or trace value changes. Declarations below are byte-verbatim moves
// from GorAVPlaybackCore/StereoLookProducer.swift (4 structs) and
// GorAVPlaybackCore/StereoLookStageSource.swift (4 types); the distance trace
// lives in StereoLookDistanceTrace.swift in this same module, moved whole.

/// Session state the push consults (pin c455d945 ll.11-30, 424-425,
/// 898). `layout` uses the Lua's own integer encoding:
/// 0 mono (and flat-2d3d), 1 flat SBS, 2 flat TB, 3 VR180 SBS, 4 VR180 TB,
/// 5 VR360 mono, 6 VR360 TB. The 180/360 discrimination is NOT derivable
/// from the spmeta/resolver vocabulary (spmeta.h: the registry does not
/// carry it); the session authority supplies it.
