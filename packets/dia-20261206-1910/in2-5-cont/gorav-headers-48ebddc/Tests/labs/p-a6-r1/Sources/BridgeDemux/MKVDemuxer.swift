import Foundation

/// Matroska/WebM demuxer producing compressed packets in file order with
/// rational timestamps, matching ffmpeg 4.4.2's matroska demuxer semantics:
///  - Stream time base is TimestampScale / 1e9 seconds (default
///    TimestampScale = 1000000 ns, i.e. a 1/1000 s time base).
///  - Packet PTS = DTS = Cluster Timestamp + block timecode, in time-base
///    units. A block in a cluster without a Timestamp element yields nil
///    timestamps (never zero).
///  - Packet duration: BlockDuration when present, else DefaultDuration *
///    laces / TimestampScale (truncating integer division), else 0. A zero
///    duration on PCM audio is filled from the frame size, mirroring
///    ffmpeg's generic fill: floor(frame_samples * tb_den / (rate * tb_num)).
/// P-A6-R1: HEVC DTS uses SPS reorder depth and a bounded per-track PTS
/// buffer. Startup DTS is nil until that depth is filled; never invented zero.
/// EAC3 duration comes from its syncframe block count, not a fixed 32 ms value.
/// Xiph and fixed-size lacing are supported; EBML lacing throws.
