import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

// S5 integration milestone 3: CoreSeekDriver against the REAL FFmpeg adapter on the REAL k3.
// nativeReady end-to-end: open -> binding -> core seek turn -> receipt -> ACK -> post-seek
// backward-keyframe landing verified against the same adapter's sequential pass (self-consistent,
// NOT an independent oracle). NOT Mac native; locked Linux libs.

