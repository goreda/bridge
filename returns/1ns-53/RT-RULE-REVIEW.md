# RT-RULE-REVIEW: hushu-v8 C++ core, real-time rule (packet 1ns-53)

Status: EXECUTED (static read of source). NOT_RUN: no build, no run, no timing, no sanitizer. No files held, no push.

Input: hushu-v8-bridge-32549cd7.tgz, sha256 9dde194913e0940e5218b1494f406dba4dc9ad3aa21a381af7efa2014218ffd4. Matches the expected hash. The file name carries the suffix -32549cd7, the hash does not.

Scope: src/ (core, stages, dsp) and include/hushu/hushu.h. wrappers/, tests/, tools/, bench/, research/ not reviewed.

Rule as given in the task message: in hushu_chain_process, no alloc, no locks, no blocking, no unbounded loops, no first-call setup. I could not open packets/dia-20261207-1415/1ns-53/TASK.md (not in the tgz, no clone). If TASK.md words the rule differently, this review needs a re-check against it.

Method note: the task said grep and sed only. I also used tar, sha256sum, cat -n and find to unpack and read. Nothing was compiled or run.

Assumptions: 44.1 kHz, hop hp=128 (about 344 hops/s per detector), Nf=2048, default stage parameters. B = block_frames.

## Headline

Verdict: the live path BREAKS the rule. hushu_chain_process allocates on every block, in the chain and in both live stages (hit_detect, transient_restore_hd), and again on every 128-sample hop (FFT temp buffers, detector buffers, multiset and deque nodes). There are no locks, no sleeps and no I/O in the live path. The header claim at hushu.h:10 is false as the code stands. Loops are bounded. I would not call this from a live audio callback as is.

## Count line

45 sites: 13 OK, 23 BREAKS, 9 NEEDS_CHECK

## Sites (file:line, frequency, verdict)

| # | file:line | what | frequency | verdict |
|---|---|---|---|---|
| 1 | chain.cpp:19 | throw std::runtime_error when frames > block_; hushu_chain_process has no catch (api.cpp:39-41), so it terminates the host. Header :43 says any size up to block_frames. | misuse only | BREAKS |
| 2 | chain.cpp:20 | in_planes_.assign(channels, std::vector<float>(frames)) builds a temp vector each call. Also grows the inner vectors if frames exceeds any earlier size. | every block | BREAKS |
| 3 | chain.cpp:23 | ref_planes_ = in_planes_ copy assign. No alloc once capacity is reached, but allocs on the first call and whenever a block is larger than any before. | first call, then size growth | NEEDS_CHECK |
| 4 | chain.cpp:21-22,30-31 | deinterleave and interleave loops, O(channels*frames) | every block | OK |
| 5 | api.cpp:39-41 | extern C hushu_chain_process has no try/catch. Any bad_alloc from the allocations below or the throw at chain.cpp:19 ends in std::terminate. No null or negative frames check beyond chain null. | every block | BREAKS |
| 6 | api.cpp:53-62 | hushu_chain_detections walks dets_ with no sync. If called from a thread other than the process thread while push_back runs it is a data race. No lock, but not safe. | on call | NEEDS_CHECK |
| 7 | hit_detect.cpp:131 | std::vector<float> det_sig(n) | every block per stage | BREAKS |
| 8 | hit_detect.cpp:138 | std::vector<float> bp(n) | every block per stage | BREAKS |
| 9 | hit_detect.cpp:140 | std::vector<float> env(n) | every block per stage | BREAKS |
| 10 | hit_detect.cpp:156 | std::vector<float> x(Nf+n) | every block per stage | BREAKS |
| 11 | hit_detect.cpp:160-162 | fr(Nf), spec(Nf/2+1), P(Nf/2+1): 3 allocs | every block per stage | BREAKS |
| 12 | hit_detect.cpp:189 | merged(Nf+n) allocated per channel | every block, per channel | BREAKS |
| 13 | hit_detect.cpp:183 | dets_.push_back: unbounded growth over a session, reallocates at capacity | every detection | BREAKS |
| 14 | hit_detect.cpp:154 | memcpy of n floats into envh_ (size 10554 at 44.1k). Overflows heap if block_frames > ~10.5k. create() only checks >= 32. | every block | NEEDS_CHECK |
| 15 | hit_detect.cpp:146-153 | envh_ memmove/memset shift, bounded by buffer size (~42 KB) | about every 0.1 s | OK |
| 16 | hit_detect.cpp:163-185 | frame loop is n/hp iterations; refine loop :175 at most 1543 iterations. Both bounded. | every block, per fire | OK |
| 17 | hit_detect.cpp:56 | std::vector<float> ref(nb) in process_frame | every hop (128 samples, ~344/s at 44.1k) per stage | BREAKS |
| 18 | hit_detect.cpp:51-52 | first-call setup in process: floor_.assign(P, P+nb) allocates (floor_ is empty until here) | first frame only | BREAKS |
| 19 | hit_detect.cpp:67-68 | past_ ring shift by vector copy-assign, 5 x 1025 floats. No alloc after the first call. | every hop | OK |
| 20 | hit_detect.cpp:71-72 | ~290 log10 per hop, bounded loops | every hop | OK |
| 21 | hit_detect.cpp:12,16 | TrailQ multiset insert and erase: node alloc and free, twice per hop (q_lo_, q_hi_) | every hop per stage | BREAKS |
| 22 | hit_detect.cpp:13,17 | TrailQ deque push_back/pop_front: chunk alloc and free as it rolls | about every 64 hops | BREAKS |
| 23 | hit_detect.cpp:21-23 | std::advance over a multiset: 3 walks of up to win (689 nodes at 44.1k, scales with sample rate), pointer chasing | every hop, twice | NEEDS_CHECK |
| 24 | hit_detect.cpp:76-79, filters.cpp:73-83 | floor_ (float) and SosFilter state (double) decay with no flush-to-zero set. Denormal slowdowns possible after long digital silence. | continuous | NEEDS_CHECK |
| 25 | hit_detect.cpp:188-194 | delay line shift: 3 memcpys of Nf floats per channel, bounded | every block | OK |
| 26 | fft.cpp:70 | std::vector tmp(in, in+n) inside cfft (portable backend), 2048 complex floats | every FFT, i.e. every hop per stage | BREAKS |
| 27 | fft.cpp:97 | std::vector full(n_) inside rfft, both backends (vDSP path included) | every hop per stage | BREAKS |
| 28 | filters.cpp:73-88 | SosFilter::process_block: bounded, no alloc | every block | OK |
| 29 | transient_restore_hd.cpp:58-60 | dref, dout outer vectors plus resize per channel: 2 + 2*channels allocs | every block | BREAKS |
| 30 | transient_restore_hd.cpp:66 | det_sig(n), env_in(n) | every block | BREAKS |
| 31 | transient_restore_hd.cpp:73 | env(n) | every block | BREAKS |
| 32 | transient_restore_hd.cpp:105 | x(Nf_+n) | every block | BREAKS |
| 33 | transient_restore_hd.cpp:109-111 | fr, spec, P: 3 allocs | every block | BREAKS |
| 34 | transient_restore_hd.cpp:132 | dets_.push_back: unbounded growth, realloc at capacity | every detection | BREAKS |
| 35 | transient_restore_hd.cpp:78-95 | history memmove of 2*channels+2 arrays (~46 KB each), bounded | about every 0.1 s | OK |
| 36 | transient_restore_hd.cpp:99-103,143-149 | history write and emit loops, bounded by n | every block | OK |
| 37 | transient_restore_hd.cpp:112-139,136 | frame loop n/hp_; bump max loop is bump_.size() (1234 at default). Bounded. | every block, per fire | OK |
| 38 | transient_restore_hd.cpp:99 | xh_/dh_/wh_ write overflows heap if block_frames > ~9.4k at 44.1k after the first shift (cap 11474). No check in create or process. | every block | NEEDS_CHECK |
| 39 | transient_restore_hd.cpp:142,23,44,80 | Delay is the literal 2048 in 4 places, not derived from refine_back + pre_. Bump start is t_on - pre_ and t_on can be 1543 before frame end, so pre_ms above about 11.4 ms (505 samples) puts the bump start in samples already emitted. Head of the bump is lost silently. pre_ms is a config parameter. | per hit, when pre_ms > 11.4 | NEEDS_CHECK |
| 40 | hit_detect.cpp:159-166, transient_restore_hd.cpp:108-112 | Frame grid restarts at each block end. If n is not a multiple of hp (128), the last n%hp samples get no frame and the next frame is up to 255 samples after the last one. Detector output depends on block size. Not an RT rule issue, a result-stability issue. | every block with n%128 != 0 | NEEDS_CHECK |
| 41 | chain.cpp:24-29 with hit_detect + transient_restore_hd in one chain | ctx.reference is the undelayed input but ch is already delayed 2048 by hit_detect, so TR computes (ref - out) misaligned by 2048. Delay sum 4096 is right, band difference is not. | every block, that config only | NEEDS_CHECK |
| 42 | hushu.h:10 | Header promises "No allocation and no locks inside hushu_chain_process". No locks found. Allocation is present on every block (rows above). The promise is false as written. | n/a | BREAKS |
| 43 | registry.cpp:7-10, stage.hpp:49, api.cpp:17 | function-local statics (init guard) and Registry map lookup. Only reached from create or detections(), not from process. | create time | OK |
| 44 | v7_stage.cpp, stft.cpp, spectral.cpp, wav.cpp, pcg64.hpp | Heavy allocs, sorts, NMF loops, but v7 isLive() is false (v7_stage.cpp:268) and chain.cpp:29 skips non-live stages. Reached only from process_offline (chain.cpp:41-42). stft/wav includes in live stages are hann_symmetric in init only. | offline only | OK |
| 45 | chain.cpp:34-72, api.cpp:43-51 | process_offline: allocs and whole-file loops, by design offline | offline only | OK |

## Rough allocation count per call (default chain, mono, 44.1 kHz)

Per hop per live detector stage: ref vector (1), multiset nodes (2 inserts, 2 frees), FFT tmp (1) and FFT full (1), so about 4 allocs. At 344 hops/s that is about 1400 allocs/s per stage, plus about 11 allocs per block per stage. Not measured, counted from the source.

## Ring-buffer reported delay vs code delay

- hit_detect: reported lookaheadFrames() = 2048 (hit_detect.hpp:61). Code: delay_line_ holds Nf=2048 samples per channel (hit_detect.cpp:117, 188-194), output is input delayed by 2048. MATCH. It is a shift buffer with memcpy, not an index ring.
- transient_restore_hd: reported 2048 (transient_restore_hd.cpp:23). Code emits at clock_ - 2048 (:142), first 2048 outputs are zeros. MATCH at default parameters.
- Chain: delay_ is the sum of live-stage lookaheads (chain.cpp:14). hit_detect + transient_restore_hd = 4096 frames (92.9 ms), consistent with the code. README and CHANGELOG say 46.4 ms, true per stage, and only at 44.1 kHz (42.7 ms at 48 kHz). Pre-pass stages (v7) are excluded from live delay, which is correct, and process_offline trims delay_ (chain.cpp:71).
- Where reported and code delay can diverge: (a) pre_ms above about 11.4 ms: the delay stays 2048 but the bump needs 1543 + pre_ samples. (b) 2048 is a literal in four places, so it only holds while HitDetector Nf stays at its default. (c) hit_detect + transient_restore_hd in one chain: delay total is right, reference alignment is wrong (see site list).
- Detection timestamps (time_s) are on the input timeline, not the delayed output timeline. Host must add the reported delay if it compares them to output.

## Honest summary for our own code

1. Allocation on every block and every hop is the main break. Fix is preallocation in init: scratch buffers sized to block_frames, FFT with preallocated work buffers (the rfft full and cfft tmp vectors), a fixed-size sorted array or two-heap/ring structure instead of multiset and deque, and a reserved dets_ ring with a cap.
2. Nothing in the live path catches exceptions. Make hushu_chain_process noexcept in effect: reject frames > block_ by returning, not throwing.
3. block_frames needs an upper bound in hushu_chain_create. Above about 9.4k (TR) or 10.5k (hit_detect) frames the history buffers overflow.
4. hushu_chain_detections needs a documented thread rule or a lock-free single-producer ring.
5. Not checked and worth a run: heap allocation counter or a malloc hook under a test chain, ThreadSanitizer for the detections call, denormal timing on silence.
