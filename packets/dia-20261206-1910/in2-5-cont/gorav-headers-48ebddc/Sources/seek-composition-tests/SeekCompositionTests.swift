// M4 seek-composition integration tests (Linux): drive the ACTUAL extracted
// BoundAudioPump.run + SeekOrchestration.coordinateSeekAudio with the REAL
// audio provider (73d2ea6c) and REAL fixtures. Covers: initial NIL
// correlation open (r3 bug class), video-refused sink-intact ordering,
// video-committed + ringResetRefused -> typed mute (r4b split-commit fix),
// video-committed + real provider seek resume, and the +100ms fixture's
// shared-anchor first-push delay vs canonical.
import Foundation
import GorAVCore
import GorAVPlaybackCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVSeekComposition

