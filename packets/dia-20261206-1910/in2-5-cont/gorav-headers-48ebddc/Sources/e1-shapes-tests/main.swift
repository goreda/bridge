// E1-SHAPES (arch-196v r2 item 2b/2c): the arch-196t r3 E1 gate on the
// generated real-media corpus (kits/e1-corpus), through the REAL product
// path - GorAVEmbeddedSession open -> demux -> decode -> present -> audio -
// not the lab MP4Demuxer/avcC harness (e1-headless-tests covers that shape).
// Scaffolding mirrors b-gate-tests (Task { @MainActor in } + venue-only
// NSWindow/NSView host + NSApplication.run per MetalCheck, see below); GorAVEmbeddedSession is @MainActor
// with init(hostView:runID:).
//
// Shapes (generated, no owner bytes):
//   e1-mkv-hevc10-dts.mkv   the owner's refusal shape
//   e1-mkv-h264-ac3.mkv
//   e1-mp4-h264-aac.mp4
//   e1-mkv-pgs.mkv          h264+aac+hdmv_pgs_subtitle
//
// Gate per shape (arch-196t r2 item 4c): frames presented > 240, real audio
// callbacks > 0, close < 300 ms. Requires the full-codec FFmpeg 7.1 provider
// (kits/ffmpeg-configure-diff/full-codec-provider-7.1{,-dav1d} recipes); with
// the codec-minimal provider the open refuses typed and the shape reports
// NOT_RUN (exit 2), never a guess.
//
// Usage:  swift run e1-shapes-tests <fixture> [timeoutSeconds]
// Driver: scripts/ci/e1-shapes.sh  (all 4 corpus shapes)
// Exit: 0 PASS, 1 FAIL, 2 NOT_RUN (typed, e.g. decoder missing / no Metal),
//       77 UNRUN (non-macOS).

import Foundation
import Dispatch
