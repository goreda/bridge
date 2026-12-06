// M4 seek pacing re-anchor test (Linux): proves the post-seek pace preserves
// the measured late-start gap in ACTUAL pace - the first post-seek frame
// shows on arrival and later frames pace by pts deltas - instead of the
// raw-wall defects: forward seek = wait for the whole seek distance,
// backward seek = drop-storm to EOF. Pure Swift fakes; no FFmpeg.
import GorAVPlaybackCore
import Foundation

import Foundation
