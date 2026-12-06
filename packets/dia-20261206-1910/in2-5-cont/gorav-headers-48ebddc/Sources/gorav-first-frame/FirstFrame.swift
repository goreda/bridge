import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter

// gorav-first-frame: decodes the pinned fixture through the gorav Swift adapter
// (snapshot route: immutable snapshot -> custom AVIO -> ppm_pipe -> ppm) and
// prints the adapter's own frameDigest vs the pinned independent oracle.
