import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

// r14 (from r13): decode the kit's pinned mpeg4 fixture through the gorav adapter and write
// every frame as a binary PPM (RGB), 1-based names, so a script can compare them
// with mpv's frames of the same file. Uses the same calls as playback-test and
// ShellFrameSource (both compiled on the owner's Mac per the r10 record).
