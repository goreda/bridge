// Hushu v8 - gorav PCM-path wrapper (shell).
//
// gorav side of "one core, two wrappers, developed together" (v8 plan
// section 3). Thin adapter only: s16le interleaved stereo blocks <-> float32,
// around the C ABI. No DSP here. The pattern follows the gorav output-boost
// precedent: everything is preallocated at construction, process() is
// allocation-free and lock-free, safe before render.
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
    // chain: config text, e.g. "transient_restore_hd" for the live chain.
    // The live chain contains no pre-pass stages; check prepassOk().
    HushuBlock(const char* chainConfig, int sampleRate, int channels, int blockFrames)
        : channels_(channels), blockFrames_(blockFrames) {
        chain_ = hushu_chain_create(chainConfig, sampleRate, channels, blockFrames);
        buf_.resize((size_t)blockFrames * channels);
    }
    ~HushuBlock() { if (chain_) hushu_chain_destroy(chain_); }
    HushuBlock(const HushuBlock&) = delete;
    HushuBlock& operator=(const HushuBlock&) = delete;

    bool ok() const { return chain_ != nullptr; }
    bool prepassOnly() const { return chain_ && hushu_chain_has_prepass(chain_); }
    int64_t delayFrames() const { return chain_ ? hushu_chain_delay_frames(chain_) : 0; }

    // In-place on an interleaved s16le block, allocation-free.
    void process(int16_t* pcm, int64_t frames) {
        if (!chain_ || frames > blockFrames_) return;
        for (int64_t i = 0; i < frames * channels_; i++) buf_[i] = (float)pcm[i] / 32768.0f;
        hushu_chain_process(chain_, buf_.data(), frames);
        for (int64_t i = 0; i < frames * channels_; i++) {
            float v = buf_[i] * 32767.0f;
            v = v > 32767.0f ? 32767.0f : (v < -32768.0f ? -32768.0f : v);
            pcm[i] = (int16_t)(v >= 0 ? v + 0.5f : v - 0.5f);
        }
    }

private:
    hushu_chain_t* chain_ = nullptr;
    int channels_, blockFrames_;
    std::vector<float> buf_;
};

} // namespace gorav
