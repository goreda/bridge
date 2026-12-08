// Chain: the block processor. Owns the ordered stages, the interleave
// conversion, the reference (unprocessed input) side info, and the delay
// accounting. Live: hushu_chain_process feeds blocks through live stages
// only. Offline: run pre-pass stages whole-file first, then the live stages
// in blocks, and trim the total lookahead delay so the export aligns.
#pragma once
#include "stage.hpp"
#include "registry.hpp"
#include <memory>
#include <vector>

namespace hushu {

class Chain {
public:
    Chain(int sr, int channels, int block_frames) : sr_(sr), channels_(channels), block_(block_frames) {
        // Live-path planes preallocated to the maximum block; process()
        // only ever resize()s within this capacity, so it never allocates.
        in_planes_.assign(channels_, std::vector<float>(block_));
        ref_planes_.assign(channels_, std::vector<float>(block_));
    }
    void add_stage(std::unique_ptr<Stage> s);
    void finalize();   // init stages, compute totals

    int sr() const { return sr_; }
    int channels() const { return channels_; }
    int block_frames() const { return block_; }
    int n_stages() const { return (int)stages_.size(); }
    Stage* stage(int i) { return stages_[i].get(); }

    bool has_prepass() const { return has_prepass_; }
    int64_t delay_frames() const { return delay_; }

    // live: interleaved in place, live stages only, any frames <= block_.
    // Returns 0 on success, -1 when frames is out of range (block left
    // unprocessed). Never throws.
    int process(float* interleaved, int64_t frames);
    // offline: full chain, delay-compensated
    void process_offline(const float* in, float* out, int64_t frames);

private:
    int sr_, channels_, block_;
    std::vector<std::unique_ptr<Stage>> stages_;
    bool has_prepass_ = false;
    int64_t delay_ = 0;
    std::vector<std::vector<float>> in_planes_, ref_planes_;
    // Reference delay line: the last delay_ + block_ input samples per
    // channel. Each live stage gets the chain input delayed by the sum of
    // the lookaheads of the live stages BEFORE it (derived from
    // Stage::lookaheadFrames()), so its reference matches the signal it
    // sees (1ns-56). Sized in finalize(); process() only memmoves.
    std::vector<std::vector<float>> ref_hist_;
};

} // namespace hushu
