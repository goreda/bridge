import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

// K3 playback-loop proof: path route (mp4/mpeg4 admission), pull-to-EOS,
// per-frame adapter frameDigest vs the shipped C-oracle, clean teardown.
