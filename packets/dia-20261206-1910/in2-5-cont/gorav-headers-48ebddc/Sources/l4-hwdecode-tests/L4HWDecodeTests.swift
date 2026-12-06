// L4 (block 168 m2): VideoToolbox decode with measured software fallback -
// Linux-host decision/receipt checks. Off-Darwin the C shim returns -2 and
// decode proceeds in software; these tests pin THAT contract plus the
// admission matrix (168: h264/hevc attempt VT, mpeg4/av1 stay software).
// Native VT execution is the owner-kit leg (m2 kit 11-06) and is NEVER
// claimed from this host.
import Foundation
import CFFmpeg
import GorAVCore
import GorAVPlaybackCore
import GorAVFFmpegAdapter

