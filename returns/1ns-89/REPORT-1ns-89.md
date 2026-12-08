# REPORT 1ns-89 - G-017(i): is the aac seek(0) difference caused by the m4a edit list?
Status: EXECUTED (all measurements). Product decoder: NOT_RUN (not on the bridge).
No audibility judgement.

## Setup
Signals: sine440 = 1ns-74 gen_aac.m4a; noise+burst = 1ns-86 sig2_aac.m4a. Per signal,
three files from the same encode: (1) el.m4a = the 1ns-86 file (m4a, priming edit
list, first packet pts=-1024); (2) noel.m4a = (1) remuxed -c:a copy via an ADTS
round-trip (8.1.3-instinct: -i (1) -c:a copy x.aac, then -i x.aac -c:a copy (2);
the ADTS demuxer carries no priming side data, so the remuxed m4a has an elst atom
but no priming trim); (3) adts.aac = the intermediate raw ADTS. Decoder: the n7.1
minimal CLI of 1ns-83 (+pcm_f32le output from 1ns-86); ONE flag added for this
card: --enable-demuxer=aac (the ADTS demuxer); nothing else changed. All decodes
mono f32le 48 kHz; metrics as in 1ns-86 (frames = positions |d| > 1e-7).

## Table (pasted by script; plain vs -ss 0, n7.1 CLI)
| signal | file (pair) | window | frames | ms | peak dBFS | RMS dBFS | relative dB |
|---|---|---|---|---|---|---|---|
| sine440 | (1) el.m4a plain vs -ss 0 | first100ms | 24522 | 700.9 | -17.2 | -30.6 | -9.5 |
| sine440 | (1) el.m4a plain vs -ss 0 | wholespan | 24522 | 700.9 | -17.2 | -39.0 | -17.9 |
| sine440 | (2) noel.m4a plain vs -ss 0 | both | 0 | 0.0 | none | -inf | n/a |
| sine440 | (3) adts plain vs -ss 0, aligned +51200 | head 21.3 ms | 1024 | 21.3 | -17.6 | -23.7 | -2.6 |
| noise+burst | (1) el.m4a plain vs -ss 0 | first100ms | 32000 | 682.7 | -10.0 | -23.9 | -3.4 |
| noise+burst | (1) el.m4a plain vs -ss 0 | wholespan | 32000 | 682.7 | -10.0 | -26.2 | -10.5 |
| noise+burst | (2) noel.m4a plain vs -ss 0 | both | 0 | 0.0 | none | -inf | n/a |
| noise+burst | (3) adts plain vs -ss 0, aligned +51200 | head 21.3 ms | 1024 | 21.3 | -9.6 | -23.8 | -3.7 |

(2) plain and -ss 0 are bit-identical (145408 samples each, both signals).
(3) on n7.1: -ss 0 does NOT land at 0: the output is 94208 samples covering
plain[51200..145407] (starts 1066.67 ms = 50 aac frames into the content); its
first 1024 samples match no position in plain (fresh-decode head, the table row
above), samples 1024..94207 are bit-identical to plain at offset +51200. On
8.1.3-instinct the same ADTS files give -ss 0 == plain, bit-identical, full
length (145408), so the mislanding is n7.1's raw-ADTS seek path, not the file.

## ignore_editlist and head questions
- (1) decoded with mov demuxer -ignore_editlist 1 vs plain decode of (2): 145408
  vs 145408 samples, BIT-IDENTICAL, both signals.
- Plain (1) vs plain (2): differ at the head by exactly 1024 samples: (1) plain is
  bit-identical to (2) plain[1024:], i.e. without the edit-list trim the 1024
  priming samples are delivered. (2) plain and (3) plain are bit-identical too.

## One line per signal
- sine440: only (1) m4a WITH the priming edit list shows a seek(0) difference
  (24522 samples over 700.9 ms, peak -17.2 dBFS); (2) noel shows none
  (bit-identical); (3) ADTS shows no priming difference, but n7.1 -ss 0 lands
  51200 samples into the stream (fresh-decode head frame, then bit-identical).
- noise+burst: same shapes: only (1) shows it (32000 samples over 682.7 ms,
  peak -10.0 dBFS); (2) none; (3) as for sine440 (head frame peak -9.6 dBFS).

Answer: yes - on the n7.1 CLI the seek(0) difference appears only with the m4a
priming edit list; dropping the edit list (or decoding with -ignore_editlist 1)
makes plain and -ss 0 agree bit-for-bit.

secret scan: clean
