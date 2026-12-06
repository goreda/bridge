import Foundation

/// ISO BMFF (MP4/MOV) demuxer producing compressed packets with rational
/// timestamps, matching ffmpeg 4.4.2's mov demuxer. Supports progressive
/// (stbl-described) and fragmented (moof/mdat) files, or a mix.
///
/// Timestamp model (validated against ffprobe 4.4.2 output):
///  - Progressive samples: DTS starts at -(media_time) of the first
///    non-empty edit-list entry, minus dts_shift (the magnitude of the most
///    negative CTTS v1 offset). PTS = DTS + dts_shift + CTTS offset.
///    Duration = the sample's STTS delta.
///  - Fragmented samples: DTS starts at the traf's tfdt
///    baseMediaDecodeTime (minus the moov edit-list offset) or, without
///    tfdt, continues after the previous fragment's end; it advances by
///    each sample's duration (trun entry, else tfhd default, else trex
///    default). PTS = DTS + trun CTS offset (0 when absent). Duration is
///    the resolved per-sample value from the fragment tables.
///  - Emission order across tracks (seekable input): the pending sample
///    with the smallest DTS wins, except that samples within a one-second
///    DTS window are ordered by file position (ffmpeg mov_find_next_sample;
///    DTS values are compared after conversion to microseconds with
 ///   round-to-nearest).
/// This covers single-entry edit lists (including the AAC priming edit with
/// media_time = 1024 written by ffmpeg's muxer) and constant delta tables.
