import Foundation

/// ISO BMFF (MP4/MOV) demuxer producing compressed packets with rational
/// timestamps in the file's decode order, interleaved across tracks by
/// increasing DTS (ties broken by lower track index), matching the packet
/// order of ffmpeg's mov demuxer.
///
/// Timestamp model (validated against ffprobe 4.4.2 output):
///  - Per-sample DTS starts at -(edit-list media_time) of the first
///    non-empty edit, shifted further by -dts_shift, where dts_shift is the
///    magnitude of the most negative CTTS offset (ctts version 1 only).
///  - PTS = DTS + dts_shift + CTTS offset (or DTS when no CTTS table).
///  - Duration = the sample's STTS delta.
/// This covers single-entry edit lists (including the AAC priming edit with
/// media_time = 1024 written by ffmpeg's muxer) and constant delta tables.
