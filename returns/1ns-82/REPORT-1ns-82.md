# 1ns-82: aac in m4a: why ffmpeg -ss 0 differs from plain decode (card G-017e)

EXECUTED (Linux). ffmpeg/ffprobe 8.1.3-instinct, PyAV 17.1.0 (libavcodec
62.28.101), numpy 2.2.6, n7.1 tarball (codeload tag n7.1). Tone: the 1ns-74
gen_aac.m4a (3 s 440 Hz, 48 kHz mono). Units: samples per channel; 1024 = 1
AAC frame. Product decoder NOT_RUN (not on the bridge).

(a) table (s16le 48k stereo decodes, digests pasted from sha256sum):
| container | variant | digest | first diff sample | offset |
|---|---|---|---|---|
| ADTS .aac (-c:a copy) | plain / -ss 0 | a1cdf298 | none | - |
| m4a remuxed via ADTS (no priming elst) | plain / -ss 0 | a1cdf298 | none | - |
| m4a original | plain | 20905d95 | (reference) | - |
| m4a original | -ss 0 | b3f626af | 0 | 0 (no shift) |
| m4a original | -ss 0.000001 / -noaccurate_seek / -threads 1 | b3f626af | 0 | = -ss 0 |
Sizes: ADTS/no-elst 581632 B (145408/ch, 142 frames, no trim at all; the two
decode identically); original 577536 B (144384/ch, 141 frames).

list); ADTS and the no-edit-list m4a show none; every -ss 0 variant is equal.
(b) plain vs -ss 0, same length: 1908 per-channel samples differ, all in
[0, 33394]; bit-identical from 33395 on; best offset 0 (aligning at +-1024
gives 0.02%, so NOT a priming shift). The trim is exact: plain ==
ADTS[1024:] bit-for-bit over all 144384 samples, so both variants honor the
1024 priming and what differs is decode history, not position. In float:
max diff 0.097 in output frame 0 (first half), then <=2e-05 whole-frame
ripple on frames 1-8,10-21,28-32; bit-identical from frame 33.

priming frame AVINDEX_DISCARD_FRAME (mov.c:4334) and counts
skip_samples += frame_duration (mov.c:4346-4349; straddle variant
mov.c:4315-4319); msc->start_pad = sti->skip_samples (mov.c:4435; iTunSMPB
priming also lands there at mov.c:5281); re-armed for AAC at mov.c:10251.
Delivery: demux.c:1474-1485 emits AV_PKT_DATA_SKIP_SAMPLES on the first
packet (ffprobe: pts=-1024, skip_samples=1024, flags KD); the decoder
decodes the priming frame, then drops 1024 (decode.c:325-381). Seek:
mov_read_seek (mov.c:10825) -> mov_seek_stream (mov.c:10736) lands on the
first entry with pts <= 0, i.e. media frame 1 (pts 0); skip_samples is
recomputed by mov_get_skip_samples (mov.c:10808-10822: FFMAX(start_pad -
off, 0) = 0) at mov.c:10845.

data"; seek(0) = "land past the priming frame, skip recomputed to 0", so the
decoder starts with zeroed overlap (flush zeroes saved, aac/aacdec.c:535)
and output frame 0 differs; there is no offset.

mov_read_seek -> mov_seek_stream/mov_get_skip_samples (what CLI -ss calls),
then avcodec_flush_buffers -> the aac flush of 1ns-78. Verified: PyAV
container.seek(0)+flush reproduces the CLI -ss 0 signature (26612 vs 26596
float diffs, same span). 8.x vs n7.1: no difference on this path (n8.1
mov.c:4425, :4459, :4545, :10982, :11583, :11656, :11673, :11693;
demux.c:1545-1549; aac flush identical per 1ns-78).

Residual, flagged: after a fresh start at ANY frame K the 8.1.3 AAC output
shows a ~32-frame sub-LSB ripple vs the continuous decode (CLI -threads 1
and fresh PyAV container + seek, no flush, no resampler: 26444 float diffs
in [0, 32758]). No n7.1 LC state explains >1-frame memory (flush zeroes the
only overlap state, aac/aacdec.c:535; the only other carried field is
ics->window_sequence[0], aac/aacdec.c:1344-1345; n8.1 aacdec.h adds only
USAC/MPS fields): cannot tell from n7.1 source; 8.x/-instinct-specific.
This ripple is what 1ns-74 measured as [0, 69127] s16 stereo (33.7 frames).

secret scan: clean
