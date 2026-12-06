// queue 26: demux PTS-semantics parity witness. Compares the lab BridgeDemux (MP4Demuxer/MKVDemuxer via Demuxer)
// against production avformat, per track, on the packet sequence (pts/dts/duration as reduced rationals).
// Output: DIGEST lab fnv=<x>, DIGEST av fnv=<x>, PARITY pass=N fail=M. Exit 0 only when fail=0.
// Linux only / native NOT_RUN. Usage: demux-parity-tests <file>
import Foundation
import BridgeDemux
import CFFmpeg

