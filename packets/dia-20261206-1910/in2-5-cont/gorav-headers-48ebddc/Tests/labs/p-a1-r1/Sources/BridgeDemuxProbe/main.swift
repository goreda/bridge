import Foundation
import BridgeDemux

// Crash-regression probe for P-A1-R1. Feeds crafted bytes to the demuxer
// inside a disposable process: a clean named error keeps exit code 0; a
// trap/OOM shows up as a nonzero termination status in the parent test.
//
//   BridgeDemuxProbe demux FILE
//       -> "OK tracks=T packets=N payloadBytes=B" or "ERROR <description>"
//   BridgeDemuxProbe reopen GOOD BAD [DRAIN]
//       -> "OPEN1 ...", then "REOPEN-ERROR <description>" or
//          "REOPEN-UNEXPECTED-OK", then "AFTER error <description>" |
//          "AFTER nil" | "AFTER packet ..." (stale leak)

