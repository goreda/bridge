// Hushu v8 - gorav PCM-path wrapper (shell).
//
// gorav side of "one core, two wrappers, developed together" (v8 plan
// section 3). Thin adapter only: s16le interleaved stereo blocks <-> float32,
// around the C ABI. No DSP here. The pattern follows the gorav output-boost
// precedent: everything is preallocated at construction, process() is
// allocation-free and lock-free, safe before render.
//
// Failure model (1ns-57): no exceptions, no logging, no printing.
//  - construction failures are readable as a plain value via createError();
//    ok() stays false
//  - a process() call that the core rejects (return -1/-2, or an oversize
//    block that would be rejected) leaves the PCM block completely
//    untouched (no float round trip) and is counted: lastError() and
//    failedBlocks(). Counting is two integer stores: no allocation, no
//    locks, no printing.
//
// Integration notes for the gorav side:
//  - construct at stream open (sample rate, channel count, render block size)
//  - call process() on each decoded PCM block before it is pushed to the sink
//  - the chain's lookahead delay (delayFrames()) must be absorbed by the host
//    (delay video with audio), same as any look-ahead stage
//  - the first-open pre-pass and whole-file export use
//    hushu_chain_process_offline on the same chain config, in the decode
//    thread, never on the render deadline
#pragma once
#include "../../include/hushu/hushu.h"
#include <cstddef>
#include <cstdint>
#include <vector>

namespace gorav {

class HushuBlock {
public:
    // Construction failure reason, readable as a plain value (no logging).
    enum CreateError : int {
        kCreateOk = 0,             // chain created, ok() is true
        kCreateBadBlockFrames = 1, // block_frames outside 32..8192
        kCreateFailed = 2          // core create returned NULL (bad config etc.)
    };

    // chain: config text, e.g. "transient_restore_hd" for the live chain.
    // The live chain contains no pre-pass stages; check prepassOk().
    HushuBlock(const char* chainConfig, int sampleRate, int channels, int blockFrames)
        : channels_(channels), blockFrames_(blockFrames) {
        if (blockFrames < HUSHU_MIN_BLOCK_FRAMES || blockFrames > HUSHU_MAX_BLOCK_FRAMES) {
            createError_ = kCreateBadBlockFrames;
            return;
        }
        chain_ = hushu_chain_create(chainConfig, sampleRate, channels, blockFrames);
        if (!chain_) {
            createError_ = kCreateFailed;
            return;
        }
        buf_.resize((size_t)blockFrames * channels);
    }
    ~HushuBlock() { if (chain_) hushu_chain_destroy(chain_); }
    HushuBlock(const HushuBlock&) = delete;
    HushuBlock& operator=(const HushuBlock&) = delete;

    bool ok() const { return chain_ != nullptr; }
    bool prepassOnly() const { return chain_ && hushu_chain_has_prepass(chain_); }
    int64_t delayFrames() const { return chain_ ? hushu_chain_delay_frames(chain_) : 0; }

    // Construction failure reason (kCreateOk when ok()).
    int createError() const { return createError_; }
    static const char* createErrorText(int e) {
        switch (e) {
            case kCreateOk: return "ok";
            case kCreateBadBlockFrames: return "block_frames outside 32..8192";
            case kCreateFailed: return "hushu_chain_create failed";
            default: return "unknown";
        }
    }

    // Last hushu_chain_process error seen by process() (0 since construction
    // or the last successful block), and the total number of failed blocks.
    // integration note (1ns-65): a core return of -3 (non-finite input) is
    // already covered here: record() counts it in failedBlocks_ and the PCM
    // block is left untouched; s16 input cannot be NaN/Inf, so -3 can only
    // come from a future float entry point.
    int lastError() const { return lastError_; }
    int64_t failedBlocks() const { return failedBlocks_; }

    // In-place on an interleaved s16le block, allocation-free.
    // On any failure the PCM block is left untouched.
    void process(int16_t* pcm, int64_t frames) {
        if (!chain_) return; // construction failure is on createError()
        if (frames > blockFrames_) { record(-1); return; }
        for (int64_t i = 0; i < frames * channels_; i++) buf_[i] = (float)pcm[i] / 32768.0f;
        int r = hushu_chain_process(chain_, buf_.data(), frames);
        if (r != 0) { record(r); return; } // no write-back: PCM untouched
        lastError_ = 0;
        for (int64_t i = 0; i < frames * channels_; i++) {
            float v = buf_[i] * 32767.0f;
            v = v > 32767.0f ? 32767.0f : (v < -32768.0f ? -32768.0f : v);
            pcm[i] = (int16_t)(v >= 0 ? v + 0.5f : v - 0.5f);
        }
    }

private:
    void record(int err) { lastError_ = err; failedBlocks_++; }

    hushu_chain_t* chain_ = nullptr;
    int channels_, blockFrames_;
    std::vector<float> buf_;
    int createError_ = kCreateOk;
    int lastError_ = 0;
    int64_t failedBlocks_ = 0;
};

} // namespace gorav
