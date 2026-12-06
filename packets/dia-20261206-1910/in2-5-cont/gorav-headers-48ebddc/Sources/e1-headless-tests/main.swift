import Foundation
import Dispatch
import BridgeDemux
import AudioMasterScheduler
import CFFmpeg
import GorAVPlaybackCore
import GorAVFFmpegAdapter

// E1Headless (block 189g item 1, fixture per 189h): fixtures/e1-h264-aac-10s.mp4
// through lab-a demux -> h264 sw decode -> p-a2 scheduler -> g3 presenter
// offscreen -> audio out. Asserts: frames presented > 240, real audio
// callbacks, close < 300 ms; mac CI. clip-bbb-10s.mov remains accepted as a
// demux-regression fixture only (no mp4v decoder per 189h: typed NOT_RUN).
//
// Stage status (default architect to review):
//   DEMUX      REAL - container-sniffing BridgeDemux MP4/Matroska.
//   MKV        REAL AVC/AAC CodecPrivate decode and PGS event/oracle legs.
//   SCHEDULER  Full every-frame SHA readback preflight, then timed replay;
//              exact timed-upload SHA equality, no maxLate tolerance change.
//   DECODE     REAL - packet-level software decode of the lab-demuxed h264
//              packets via CFFmpeg avcodec with the container's avcC record.
//              Single-pass pull: the decoder emits presentation order.
//   AUDIO      DEMUX-LEVEL ONLY - aac packet asserts; goreda owns AAC decode
//              and the 48 kHz feed in E1AudioOut (contract pending, Main 01:13).
//   SCHEDULER  REAL - vendored p-a2 AudioMasterScheduler; paced on goreda's
//              real audio clock under E1_WITH_AUDIO_OUT, perfect-clock
//              simulation otherwise.
//   PRESENTER  REAL on macOS (presenter-mac.swift), TYPED-UNRUN elsewhere.
//   AUDIO-OUT  REAL on mac CI with -Xswiftc -DE1_WITH_AUDIO_OUT against
//              goreda's landed E1AudioOut (cherry-pick of 88a46e7, verified
//              byte-identical): start(pcm:, sampleRate: 48000, channels: 2),
//              real AudioUnit render callbacks anchor the scheduler.
// Exit codes: 0 pass, 1 fail, 2 NOT_RUN, 77 UNRUN (typed-unlanded legs).
//
// 189k PERMANENT ENGINE RULE (owner block 189k via Main): the readiness
// ordering below is owned by ReadinessAnchorSession in GorAVPlaybackCore,
// not by this harness. The harness performs the real decode/present/clock
// work but moves through the engine's typed gates: the audio clock starts
// only after frame 0 is decoded AND presented (anchorPresentedNow ->
// requestClockStart), frame 0 takes no scheduler decision, and a pre-anchor
// clock start is a typed engine refusal (E1_SKIP_WARMUP witness). Seek
// ordering (flush, new anchor, clock restart) is engine state too; the
// POST-SEEK witness below exercises it. maxLate and all asserts unchanged.

