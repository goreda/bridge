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
}

int Chain::process(float* interleaved, int64_t frames) {
    if (frames < 0 || frames > block_) return -1;   // block left unprocessed
    // resize() stays within the capacity reserved in the ctor: no allocation.
    for (int c = 0; c < channels_; c++) {
        in_planes_[c].resize(frames);
        for (int64_t i = 0; i < frames; i++) in_planes_[c][i] = interleaved[i * channels_ + c];
    }
    for (int c = 0; c < channels_; c++) {
        ref_planes_[c].resize(frames);
        std::memcpy(ref_planes_[c].data(), in_planes_[c].data(), sizeof(float) * (size_t)frames);
    }
    BlockContext ctx;
    ctx.sr = sr_;
    ctx.channels = channels_;
    ctx.reference = &ref_planes_;
    for (auto& s : stages_)
        if (s->isLive()) s->process_block(in_planes_, ctx);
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
            for (auto& s : stages_)
                if (s->isLive()) s->process_block(blk, ctx);
            for (int c = 0; c < channels_; c++)
                std::copy(blk[c].begin(), blk[c].end(), cur[c].begin() + pos);
        }
    }
    for (int64_t i = 0; i < frames; i++)
        for (int c = 0; c < channels_; c++)
            out[i * channels_ + c] = cur[c][i + delay_];
}

} // namespace hushu
