/* Hushu v8 - C ABI for the production core.
 *
 * One core, one C interface. The mpv audio filter and the gorav PCM path
 * both wrap this interface; neither shapes it. Swift calls it directly.
 *
 * Model: a chain is created from a text config (a list of stages with
 * parameters). Live stages process fixed-or-variable size interleaved
 * float32 blocks in place. Pre-pass stages run only through
 * hushu_chain_process_offline (first-open pass and whole-file export).
 * No allocation and no locks inside hushu_chain_process after the first
 * (warm-up) block: verified by an operator-new counter test, create +
 * one warm-up block + 1000 blocks, 0 allocations (tests/cpp/test_noalloc.cpp).
 */
#ifndef HUSHU_H
#define HUSHU_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Live block size limits for hushu_chain_create, as named constants for
 * hosts that validate before calling create. The core also enforces a
 * per-stage history limit (see the create comment) which for chains
 * without transient_restore_hd can be larger than HUSHU_MAX_BLOCK_FRAMES;
 * this range is the conservative cross-chain guard from the ABI contract. */
#define HUSHU_MIN_BLOCK_FRAMES 32
#define HUSHU_MAX_BLOCK_FRAMES 8192

typedef struct hushu_chain hushu_chain_t;

/* Config text: stages separated by ';', parameters as comma-separated
 * key=value after ':'. Example:
 *   "v7:floor_db=-35,match_rms=true;transient_restore_hd"
 * Stage capability (live vs pre-pass) is a property of the stage itself,
 * not of the config. Unknown stage name or bad parameter -> NULL.
 * block_frames must be >= 32 and no larger than the strictest live
 * stage's internal history capacity, otherwise create returns NULL.
 * At 44.1 kHz that limit is 8192 frames for chains containing
 * transient_restore_hd, and 2048 + 0.1*sample_rate + 4096 (10554) for
 * hit_detect-only chains. */
/* block_frames bounds: flat floor 32; per-stage minimum (minBlockFrames,
 * default 0) and maximum (maxBlockFrames, history capacity) are enforced
 * here — create returns nullptr outside them. Since 1ns-67, hit_detect and
 * transient_restore_hd impose no minimum: sub-hop blocks are stream-locked
 * and correct. */
hushu_chain_t* hushu_chain_create(const char* config,
                                  int sample_rate,
                                  int channels,
                                  int block_frames);
void hushu_chain_destroy(hushu_chain_t* chain);

/* 1 if the chain contains any pre-pass-only stage (not runnable live). */
int hushu_chain_has_prepass(const hushu_chain_t* chain);

/* Total live delay introduced by the chain's lookahead stages, in frames.
 * The host absorbs this (delay video with audio). */
int64_t hushu_chain_delay_frames(const hushu_chain_t* chain);

/* Live path: process `frames` interleaved samples in place.
 * Runs live stages only; pre-pass stages are skipped here by design.
 * `frames` may be any size up to block_frames.
 * Returns 0 on success, -1 on bad arguments or frames > block_frames
 * (the block is left unprocessed), -2 on internal error, -3 when any
 * sample is non-finite (NaN or +/-Inf): the block is left untouched and
 * nothing is stored in stage state (1ns-65). No exception crosses the
 * C boundary. */
int hushu_chain_process(hushu_chain_t* chain, float* interleaved, int64_t frames);

/* Offline path (first-open pre-pass and export): run the FULL chain,
 * pre-pass stages included, over `frames` samples. The output is
 * delay-compensated (the live lookahead delay is trimmed, so out is
 * time-aligned with in). in and out may not alias. Returns 0 on success,
 * -1 on bad arguments, -2 on internal error, -3 when any input sample is
 * non-finite (out untouched, nothing stored; 1ns-65). */
int hushu_chain_process_offline(hushu_chain_t* chain,
                                const float* interleaved_in,
                                float* interleaved_out,
                                int64_t frames);

/* Diagnostics: detections recorded by the live hit detector stage
 * (stage index in config order). Returns the number copied.
 * The store is bounded at 4096 detections per stage; when full, the
 * OLDEST detection is dropped. Thread rule: call only from the same
 * thread as hushu_chain_process, or after it has returned; concurrent
 * calls with hushu_chain_process are a data race (no lock by design). */
typedef struct {
    double time_s;        /* refined onset time */
    double strength_db;   /* low-band lift over floor, dB */
    int klass;            /* 0 ghost, 1 medium, 2 deep */
} hushu_detection_t;
int64_t hushu_chain_detections(hushu_chain_t* chain, int stage_index,
                               hushu_detection_t* out, int64_t max_count);

const char* hushu_version(void);

#ifdef __cplusplus
}
#endif
#endif /* HUSHU_H */
