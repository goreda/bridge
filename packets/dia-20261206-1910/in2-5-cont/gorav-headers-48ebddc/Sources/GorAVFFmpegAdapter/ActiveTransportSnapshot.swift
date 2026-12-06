import Foundation
import GorAVNativeProbeKit
import CFFmpeg

/// A queue-time observation of the active AVIOContext, not a cache model.
/// nil means unavailable/not observed, never zero. No paths, URLs or headers.
