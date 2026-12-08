// TransientRestoreHD: live transient restore driven by the hit_detect
// whitened causal detector (port of hushu_lab/stages/transient_restore_hd.py).
// For each detected hit, the band-limited difference (reference - processed)
// is added back through a short raised-cosine bump. Audio is delayed by the
// declared lookahead so the bump can start before the detection instant.
#include "hit_detect.hpp"
#include "../core/registry.hpp"
#include "../dsp/stft.hpp"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <stdexcept>

namespace hushu::stages {

class TransientRestoreHD : public Stage {
public:
    explicit TransientRestoreHD(double band_lo, double band_hi,
                                double pre_ms, double hold_ms, double rel_ms)
        : band_lo_(band_lo), band_hi_(band_hi), pre_ms_(pre_ms), hold_ms_(hold_ms), rel_ms_(rel_ms) {}

    const char* name() const override { return "transient_restore_hd"; }
    bool isLive() const override { return true; }
    int lookaheadFrames() const override { return 2048; }
    // History cap is 2048 + 8192 + bump; after a shift the base is 2048, so
    // a block of up to 8192 frames always fits, independent of bump config
    // (conservative: at the default bump the true bound is 8192 + bump).
    int64_t maxBlockFrames(int /*sr*/) const override { return 8192; }
    void prepare(int64_t block_frames) override {
        dref_.assign(channels_, std::vector<float>(block_frames));
        dout_.assign(channels_, std::vector<float>(block_frames));
        det_sig_.assign(block_frames, 0.0f);
        env_in_.assign(block_frames, 0.0f);
        env_.assign(block_frames, 0.0f);
        x_.assign(Nf_ + block_frames, 0.0f);
        fr_.assign(Nf_, 0.0f);
        spec_.assign(Nf_ / 2 + 1, {0.f, 0.f});
        P_.assign(Nf_ / 2 + 1, 0.0f);
    }

    void init(int sr, int channels) override {
        sr_ = sr; channels_ = channels;
        det_.reset(new HitDetector(sr));
        Nf_ = det_->Nf; hp_ = det_->hp;
        win_ = dsp::hann_symmetric(Nf_);
        auto sos = dsp::butter_bandpass(4, band_lo_, band_hi_, sr);
        ref_filt_.clear(); out_filt_.clear();
        for (int c = 0; c < channels; c++) {
            ref_filt_.emplace_back(new dsp::SosFilter(sos));
            out_filt_.emplace_back(new dsp::SosFilter(sos));
        }
        env_a_ = 1.0 - exp(-1.0 / (0.001 * sr));
        env_state_ = 0.0;
        int pre = (int)(pre_ms_ / 1000.0 * sr), hold = (int)(hold_ms_ / 1000.0 * sr);
        int rel = (int)(rel_ms_ / 1000.0 * sr), ramp = (int)(0.002 * sr);
        // (1ns-61) Refuse a pre_ms above the provably clip-free bound, like
        // any other config error (no silent clamp). A bump starts at
        // t_on - pre (process_block) and the block carrying the detection
        // has already emitted everything before clock_ - 2048; with
        // t_on >= clock_ + hp_ - refine_back, a pre above
        // 2048 + hp_ - refine_back can lose the bump head to dead writes
        // (1ns-59). 633 samples at 44.1 kHz (refine_back truncates
        // 0.035*44100 = 1543.5 to 1543), 496 at 48 kHz.
        int64_t pre_bound = 2048 + hp_ - det_->refine_back;
        // (1ns-62) The bound is a worst case: it assumes the refine reach
        // spends the whole refine_back window, so it is <= 0 from
        // 62172 Hz up and refused every pre_ms there, default included.
        // Measured (returns/1ns-62, 1ns-58 method): at 88200 and 96000 Hz
        // the default pre 10 ms is clip-free (min margin +511 / +119
        // samples), so at those rates the limit is floored at the default
        // pre in samples and 0..10 ms is accepted. At 192000 Hz the
        // default clips in every class (refine_back 6720 vs the 2048
        // lookahead; t_on lands up to 4227 samples early, margins to
        // -2080 even at pre 0), so no floor there: only a larger
        // lookahead would fix 192000, and a delay change is out of
        // scope. Rates with no measurement keep the worst-case bound.
        int64_t pre_limit = pre_bound;
        if (sr == 88200 || sr == 96000) {
            int64_t default_pre = (int64_t)(10.0 / 1000.0 * sr);
            if (pre_limit < default_pre) pre_limit = default_pre;
        }
        if ((int64_t)pre > pre_limit) {
            char msg[224];
            if (pre_limit >= 0)
                std::snprintf(msg, sizeof msg,
                    "transient_restore_hd: pre_ms %g above limit %g ms (%lld samples at %d Hz)",
                    pre_ms_, pre_limit * 1000.0 / sr, (long long)pre_limit, sr);
            else
                std::snprintf(msg, sizeof msg,
                    "transient_restore_hd: pre_ms %g refused: no clip-free pre_ms at %d Hz (limit %lld samples)",
                    pre_ms_, sr, (long long)pre_limit);
            throw std::runtime_error(msg);
        }
        bump_.assign(pre + hold + rel, 1.0f);
        for (int i = 0; i < ramp; i++) bump_[i] = (float)i / (ramp - 1);
        for (int i = 0; i < rel; i++) bump_[pre + hold + i] = 1.0f - (float)i / (rel - 1);
        pre_ = pre;
        int64_t cap = 2048 + 8192 + (int64_t)bump_.size();
        xh_.assign(channels, std::vector<float>(cap, 0.0f));
        dh_.assign(channels, std::vector<float>(cap, 0.0f));
        wh_.assign(cap, 0.0f);
        envh_.assign(cap, 0.0f);
        t0_ = 0; clock_ = 0;
        frame_buf_.assign(Nf_, 0.0f);
        dets_.clear();
        dets_.reserve(kMaxDetections);
    }

    void process_block(std::vector<std::vector<float>>& ch, const BlockContext& ctx) override {
        int64_t n = ch[0].size();
        const std::vector<std::vector<float>>& ref = ctx.reference ? *ctx.reference : ch;
        // per-channel band-limited difference (scratch preallocated in prepare)
        if (n > (int64_t)det_sig_.size()) prepare(n);   // standalone misuse only
        std::vector<std::vector<float>>& dref = dref_;
        std::vector<std::vector<float>>& dout = dout_;
        for (int c = 0; c < channels_; c++) {
            dref[c].resize(n); dout[c].resize(n);
            ref_filt_[c]->process_block(ref[c].data(), dref[c].data(), (int)n);
            out_filt_[c]->process_block(ch[c].data(), dout[c].data(), (int)n);
        }
        // detection signal: mean of reference channels; envelope from its
        // bandpassed form (mean of per-channel dref, same for mono)
        float* det_sig = det_sig_.data();
        float* env_in = env_in_.data();
        for (int64_t i = 0; i < n; i++) {
            double a = 0.0, b = 0.0;
            for (int c = 0; c < channels_; c++) { a += ref[c][i]; b += dref[c][i]; }
            det_sig[i] = (float)(a / channels_);
            env_in[i] = (float)std::fabs(b / channels_);
        }
        float* env = env_.data();
        double es = env_state_;
        for (int64_t i = 0; i < n; i++) { es += env_a_ * ((double)env_in[i] - es); env[i] = (float)es; }
        env_state_ = es;
        // history management
        int64_t need = clock_ + n - t0_;
        if (need + 4096 > (int64_t)wh_.size()) {
            int64_t shift = clock_ - 2048 - t0_;
            if (shift > 0) {
                int64_t keep = (int64_t)wh_.size() - shift;
                for (int c = 0; c < channels_; c++) {
                    std::memmove(xh_[c].data(), xh_[c].data() + shift, sizeof(float) * keep);
                    std::memmove(dh_[c].data(), dh_[c].data() + shift, sizeof(float) * keep);
                    std::memset(xh_[c].data() + keep, 0, sizeof(float) * shift);
                    std::memset(dh_[c].data() + keep, 0, sizeof(float) * shift);
                }
                std::memmove(wh_.data(), wh_.data() + shift, sizeof(float) * keep);
                std::memset(wh_.data() + keep, 0, sizeof(float) * shift);
                std::memmove(envh_.data(), envh_.data() + shift, sizeof(float) * keep);
                std::memset(envh_.data() + keep, 0, sizeof(float) * shift);
                t0_ += shift;
            }
        }
        int64_t base = clock_ - t0_;
        for (int c = 0; c < channels_; c++) {
            for (int64_t i = 0; i < n; i++) {
                xh_[c][base + i] = ch[c][i];
                dh_[c][base + i] = dref[c][i] - dout[c][i];
            }
        }
        std::memcpy(envh_.data() + base, env, sizeof(float) * n);
        // detection over frames ending inside this block
        float* x = x_.data();
        std::memcpy(x, frame_buf_.data(), sizeof(float) * Nf_);
        std::memcpy(x + Nf_, det_sig, sizeof(float) * n);
        // (1ns-67) Same stream-locked frame grid as hit_detect: frames
        // end at absolute positions g == 0 (mod hp_); clock_ % hp_ is
        // the remainder carry across blocks (no new state). Multiples
        // of hp_ reproduce the rev8 frame sequence exactly.
        int64_t off = hp_ - clock_ % hp_;
        int64_t steps = n >= off ? 1 + (n - off) / hp_ : 0;
        int nb = Nf_ / 2 + 1;
        float* fr = fr_.data();
        std::complex<float>* spec = spec_.data();
        float* P = P_.data();
        for (int64_t si = 0; si < steps; si++) {
            int64_t fe = off + si * hp_;
            for (int k = 0; k < Nf_; k++) fr[k] = x[fe + k] * win_[k];
            fft_.rfft(fr, spec);
            for (int b = 0; b < nb; b++) P[b] = std::norm(spec[b]);
            bool fired = det_->process_frame(P);
            if (fired) {
                int64_t t_frame_end = clock_ + fe;
                int64_t a = std::max(t0_, t_frame_end - det_->refine_back);
                int64_t j0 = a - t0_, j1 = t_frame_end - t0_;
                int64_t t_on = t_frame_end;
                if (j1 - j0 >= 8) {
                    double best = -1e30; int64_t bj = j0 + 1;
                    for (int64_t j = j0 + 1; j < j1; j++) {
                        double dd = (double)envh_[j] - envh_[j - 1];
                        if (dd > best) { best = dd; bj = j; }
                    }
                    t_on = a + (bj - j0);
                }
                double strength = det_->low_lift_db(P);
                int klass = det_->classify(strength);
                push_detection(dets_, {(double)t_on / sr_, strength, klass});
                int64_t start = t_on - pre_;
                int64_t k0 = start - t0_, k1 = start + (int64_t)bump_.size() - t0_;
                if (k0 >= 0 && k1 <= (int64_t)wh_.size())
                    for (int64_t j = k0; j < k1; j++)
                        wh_[j] = std::max(wh_[j], bump_[j - k0]);
            }
        }
        std::memcpy(frame_buf_.data(), x + n, sizeof(float) * Nf_);
        // emit: y = xh + wh*dh at absolute [clock - lookahead, clock - lookahead + n)
        int64_t e0 = clock_ - 2048 - t0_;
        for (int c = 0; c < channels_; c++) {
            for (int64_t i = 0; i < n; i++) {
                int64_t j = e0 + i;
                float v = 0.0f;
                if (j >= 0) v = xh_[c][j] + wh_[j] * dh_[c][j];
                ch[c][i] = v;
            }
        }
        clock_ += n;
    }

    const std::vector<Detection>& detections() const override { return dets_; }

private:
    double band_lo_, band_hi_, pre_ms_, hold_ms_, rel_ms_;
    int sr_ = 0, channels_ = 1, Nf_ = 2048, hp_ = 128, pre_ = 441;
    std::unique_ptr<HitDetector> det_;
    dsp::FFT fft_{2048};
    std::vector<float> win_;
    std::vector<std::unique_ptr<dsp::SosFilter>> ref_filt_, out_filt_;
    double env_a_ = 0.0, env_state_ = 0.0;
    std::vector<float> bump_;
    std::vector<std::vector<float>> xh_, dh_;
    std::vector<float> wh_, envh_;
    int64_t t0_ = 0, clock_ = 0;
    std::vector<float> frame_buf_;
    std::vector<Detection> dets_;   // bounded: kMaxDetections, oldest dropped
    // per-block scratch, sized in prepare() (never allocated in process_block)
    std::vector<std::vector<float>> dref_, dout_;
    std::vector<float> det_sig_, env_in_, env_, x_, fr_, P_;
    std::vector<std::complex<float>> spec_;
};

std::unique_ptr<Stage> make_transient_restore_hd(double band_lo, double band_hi,
                                                  double pre_ms, double hold_ms, double rel_ms) {
    return std::unique_ptr<Stage>(new TransientRestoreHD(band_lo, band_hi, pre_ms, hold_ms, rel_ms));
}

} // namespace hushu::stages
