// Lane (c) playback-path wiring (arch-196y r1 item 3c / 196t r2 item 4b).
// Product binding of the LANDED LabSwrConverter seam (G0740 / 195b-N9) to the
// real libswresample of the pinned FFmpeg provider: until this file the seam
// existed only as a kit parity port with the backend protocol bound inside
// the kit. This is the product backend; the DSP stays in libswresample, the
// seam owns the state machine (generation/stale/flush, bounded pts math,
// zero-input contract). No resampling is reimplemented here.
import Foundation
import CFFmpeg
import GorAVPlaybackCore

