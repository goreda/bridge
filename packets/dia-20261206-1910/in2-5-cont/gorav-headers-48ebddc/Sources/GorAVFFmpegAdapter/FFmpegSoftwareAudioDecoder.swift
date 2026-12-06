// AUTHORED NEW (2026-10-17, review desk): audio probe adapter, K4 scope.
// Separate from the video adapter. M1 admits PCM WAV, or exactly one
// AAC/PCM audio stream beside one video stream in MOV or Matroska.
// Probe class: bounded copies, typed refusals, explicit teardown. No clock,
// no playback pacing here - pacing belongs to the playback core (K6 core).
import Foundation
import CFFmpeg
import GorAVCore
import GorAVNativeProbeKit
import GorAVPlaybackCore

