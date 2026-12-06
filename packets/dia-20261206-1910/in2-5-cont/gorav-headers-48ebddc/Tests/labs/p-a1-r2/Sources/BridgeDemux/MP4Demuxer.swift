import Foundation

/// ISO BMFF (MP4/MOV) demuxer producing compressed packets with rational
/// timestamps, matching ffmpeg 4.4.2's mov demuxer. Supports progressive
/// (stbl-described) and fragmented (moof/mdat) files, or a mix.
///
/// Timestamp model (validated against ffprobe 4.4.2 output):
///  - Progressive samples: DTS starts at -(media_time) of the first
///    non-empty edit-list entry, minus dts_shift (the magnitude of the most
///    negative CTTS v1 offset). PTS = DTS + dts_shift + CTTS offset.
///    Duration = the sample's STTS delta, with one repair (queue 28, 2026-11-08):
///    when the FINAL sample's raw delta is 0 and the track has >= 2 samples, it
///    takes the previous sample's delta (avformat does the same). A zero delta
///    with no previous sample (single-sample track) stays 0: no invented
///    duration. Re-verify against avformat on the next ffmpeg provider bump.
///    Progressive PCM-class AUDIO (queue 29 v2, 2026-11-08): FFmpeg n8.0.1
///    libavformat/mov.c mov_build_index repackets each chunk with a
///    1024-sample cap, chunk-aligned. Mirrored only when ALL hold: audio
///    track, stts is exactly one entry with delta 1, stsz default sample size
///    > 0, and a PCM-class codec fourcc (stand-in for samples_per_frame <= 1,
///    which this parser does not read). Then per stco/co64 chunk (count from
///    the stsc map) emit ceil(count/1024) packets of min(1024, remaining)
///    samples, no carry across chunks; pts = dts = the first sample's
///    accumulated dts, duration = the packet's sample count, size = samples *
///    sample size. Known gap (per-sample emission kept): samples_per_frame > 1
///    compressed audio, stts delta != 1 or multi-entry stts, non-audio tracks,
///    variable sample sizes. Residual: a PCM-fourcc track whose stsd v1/v2
///    declares samples_per_frame > 1 (nonstandard; avformat honors the
///    field) diverges - the fourcc allowlist stands in for a field this
///    parser does not read. Hardening: gate on stsd version == 0, or parse
///    the v1/v2 samples_per_frame fields and drop the allowlist. Re-verify
///    against avformat on the next ffmpeg provider bump.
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
