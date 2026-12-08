#include "chain.hpp"
#include <cstring>

namespace hushu {

void Chain::add_stage(std::unique_ptr<Stage> s) { stages_.push_back(std::move(s)); }

void Chain::finalize() {
    delay_ = 0;
    has_prepass_ = false;
    for (auto& s : stages_) {
        s->init(sr_, channels_);
        if (!s->isLive()) has_prepass_ = true;
        else { delay_ += s->lookaheadFrames(); s->prepare(block_); }
    }
    ref_hist_.resize(channels_);
    for (int c = 0; c < channels_; c++) ref_hist_[c].assign(delay_ + block_, 0.0f);
}

int Chain::process(float* interleaved, int64_t frames) {
    if (frames < 0 || frames > block_) return -1;   // block left unprocessed
    // resize() stays within the capacity reserved in the ctor: no allocation.
    for (int c = 0; c < channels_; c++) {
        in_planes_[c].resize(frames);
        for (int64_t i = 0; i < frames; i++) in_planes_[c][i] = interleaved[i * channels_ + c];
    }
    // append the current input to the reference delay line
    const int64_t S = delay_ + block_;
    for (int c = 0; c < channels_; c++) {
        std::memmove(ref_hist_[c].data(), ref_hist_[c].data() + frames, sizeof(float) * (size_t)(S - frames));
        std::memcpy(ref_hist_[c].data() + (S - frames), in_planes_[c].data(), sizeof(float) * (size_t)frames);
    }
    BlockContext ctx;
    ctx.sr = sr_;
    ctx.channels = channels_;
    ctx.reference = &ref_planes_;
    int64_t preceding = 0;   // summed lookahead of the live stages before this one
    for (auto& s : stages_)
        if (s->isLive()) {
            // reference = chain input delayed by `preceding`, matching the
            // signal this stage sees after the earlier stages' delays
            for (int c = 0; c < channels_; c++) {
                ref_planes_[c].resize(frames);
                std::memcpy(ref_planes_[c].data(), ref_hist_[c].data() + (S - preceding - frames),
                            sizeof(float) * (size_t)frames);
            }
            s->process_block(in_planes_, ctx);
            preceding += s->lookaheadFrames();
        }
    for (int c = 0; c < channels_; c++)
        for (int64_t i = 0; i < frames; i++) interleaved[i * channels_ + c] = in_planes_[c][i];
    return 0;
}

void Chain::process_offline(const float* in, float* out, int64_t frames) {
    // deinterleave the whole file
    std::vector<std::vector<float>> ch(channels_, std::vector<float>(frames));
    for (int c = 0; c < channels_; c++)
        for (int64_t i = 0; i < frames; i++) ch[c][i] = in[i * channels_ + c];
    std::vector<std::vector<float>> original = ch;
    // pre-pass stages, whole file
    for (auto& s : stages_)
        if (!s->isLive()) s->run_whole(ch, original);
    // live stages in block-sized chunks; pad so the lookahead tail flushes
    int64_t total = frames + delay_ + block_;
    std::vector<std::vector<float>> cur(channels_), ref(channels_);
    for (int c = 0; c < channels_; c++) {
        cur[c].assign(total, 0.0f);
        ref[c].assign(total, 0.0f);
        for (int64_t i = 0; i < frames; i++) { cur[c][i] = ch[c][i]; ref[c][i] = original[c][i]; }
    }
    bool any_live = false;
    for (auto& s : stages_) if (s->isLive()) any_live = true;
    if (any_live) {
        for (int64_t pos = 0; pos < total; pos += block_) {
            int64_t n = std::min<int64_t>(block_, total - pos);
            std::vector<std::vector<float>> blk(channels_), rblk(channels_);
            for (int c = 0; c < channels_; c++) {
                blk[c].assign(cur[c].begin() + pos, cur[c].begin() + pos + n);
                rblk[c].assign(ref[c].begin() + pos, ref[c].begin() + pos + n);
            }
            BlockContext ctx;
            ctx.sr = sr_; ctx.channels = channels_; ctx.reference = &rblk;
            int64_t preceding = 0;   // summed lookahead of the live stages before this one
            for (auto& s : stages_)
                if (s->isLive()) {
                    // reference = original input delayed by `preceding`
                    // (zero-padded before the stream start), matching the
                    // signal this stage sees after the earlier stages' delays
                    for (int c = 0; c < channels_; c++) {
                        rblk[c].assign(n, 0.0f);
                        int64_t src0 = pos - preceding;
                        int64_t copy0 = std::max<int64_t>(src0, 0);
                        int64_t cnt = n - (copy0 - src0);
                        if (cnt > 0)
                            std::copy(ref[c].begin() + copy0, ref[c].begin() + copy0 + cnt,
                                      rblk[c].begin() + (copy0 - src0));
                    }
                    s->process_block(blk, ctx);
                    preceding += s->lookaheadFrames();
                }
            for (int c = 0; c < channels_; c++)
                std::copy(blk[c].begin(), blk[c].end(), cur[c].begin() + pos);
        }
    }
    for (int64_t i = 0; i < frames; i++)
        for (int c = 0; c < channels_; c++)
            out[i * channels_ + c] = cur[c][i + delay_];
}

} // namespace hushu
