import Foundation
import GorAVNativeProbeKit

/// Version 1 wire format. Never copy the memory of FrameUniforms into a GPU buffer.
/// Header: magic at 0, version at 4, session at 8, parameter revision at 16.
/// All integers and Float32 bit patterns are little endian. Payload starts at 24.
