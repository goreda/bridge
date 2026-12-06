// AUTHORED_R4 replacement, r5 source revision (2026-10-16, ZDYM provider/build lane).
// NOT the pinned r1 member (pin 17071B/8d1921fd...); byte identity is not claimed.
// Role per DECODER-ONLY-TARGET-WIRING-r1: local software demux/decode adapter.
// Provider lock (P1): FFmpeg 8.0.1 @ 894da5ca, private-prefix headers/libs only.
// NOT_RUN: no compile/importer/native acceptance has run. FIXTURE-SPEC.json binds
// each finding (team2 D01-D16 + architect r4 REVISE points) to a NOT_RUN fixture.
// Header ABI (AVFrame/AVPacket field layout incl. flags (AV_FRAME_FLAG_KEY), AVPixFmtDescriptor
// fields) is pinned by the P1 provider header set and remains UNVERIFIED here.
//
// Threading honesty: nativeQueue is a serial DispatchQueue - NOT a pinned host
// thread and NOT G1 host-thread proof. It provides turn-serialization only.
import Foundation
import CFFmpeg
import GorAVCore
import GorAVNativeProbeKit
import GorAVPlaybackCore
