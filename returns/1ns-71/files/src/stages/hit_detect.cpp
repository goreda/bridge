#include "hit_detect.hpp"
#include "../dsp/stft.hpp"
#include <algorithm>
#include <cmath>
#include <cstring>

namespace hushu::stages {

static constexpr double IQRN = 1.349;

bool TrailQ::push(double v, double& med, double& iqr) {
    if (count_ == (size_t)win_) {
        double old = ring_[head_];
        head_ = (head_ + 1) % (size_t)win_;
        auto it = std::lower_bound(sorted_.begin(), sorted_.end(), old);
        if (it != sorted_.end() && *it == old) sorted_.erase(it);
    } else {
        count_++;
    }
    ring_[(head_ + count_ - 1) % (size_t)win_] = v;
    sorted_.insert(std::lower_bound(sorted_.begin(), sorted_.end(), v), v);
    size_t n = sorted_.size();
    if (n < 20) return false;
    med = sorted_[n / 2];
    iqr = sorted_[(size_t)(n * 0.75)] - sorted_[(size_t)(n * 0.25)];
    return true;
}

HitDetector::HitDetector(int sr_, int Nf_, int hp_)
    : Nf(Nf_), hp(hp_), sr(sr_),
      q_lo_(std::max(8, (int)(2.0 * sr_ / hp_))),
      q_hi_(std::max(8, (int)(2.0 * sr_ / hp_))) {
    int nb = Nf / 2 + 1;
    for (int b = 0; b < nb; b++) {
        double f = (double)b * sr / Nf;
        if (f >= 40.0 && f < 250.0) lo_idx_.push_back(b);
        if (f >= 2000.0 && f < 8000.0) hi_idx_.push_back(b);
    }
    double hop_s = (double)hp / sr;
    a_up_ = 1.0 - exp(-hop_s / 3.0);
    a_down_ = 1.0 - exp(-hop_s / 0.05);
    burn_in_ = (int)(0.5 / hop_s);
    spread_lo_ = 0.15 / sqrt((double)lo_idx_.size());
    spread_hi_ = 0.15 / sqrt((double)hi_idx_.size());
    min_gap_ = (int)(0.025 / hop_s);
    refine_back = (int)(0.035 * sr);
    past_.assign(5, std::vector<float>(nb, 0.0f));
    floor_.assign(nb, 0.0f);
    refv_.assign(nb, 0.0f);
}

bool HitDetector::process_frame(const float* P, double* zhi_out, double* zlo_out) {
    int nb = Nf / 2 + 1;
    if (first_) {
        std::copy(P, P + nb, floor_.begin());
        for (int r = 0; r < 5; r++) std::copy(P, P + nb, past_[r].begin());
        first_ = false;
    }
    // ref = max(median(past 5) or last past, floor); refv_ is preallocated scratch
    float* ref = refv_.data();
    if (past_n_ >= 3) {
        for (int b = 0; b < nb; b++) {
            float v[5] = {past_[0][b], past_[1][b], past_[2][b], past_[3][b], past_[4][b]};
            std::nth_element(v, v + 2, v + 5);
            ref[b] = std::max(v[2], floor_[b]);
        }
    } else {
        for (int b = 0; b < nb; b++) ref[b] = std::max(past_[4][b], floor_[b]);
    }
    // shift past ring
    for (int r = 0; r < 4; r++) past_[r] = past_[r + 1];
    std::copy(P, P + nb, past_[4].begin());
    past_n_++;
    double nov_lo = 0.0, nov_hi = 0.0;
    for (int b : lo_idx_) nov_lo += std::max(0.0, log10((double)P[b] / ((double)ref[b] + 1e-30)));
    for (int b : hi_idx_) nov_hi += std::max(0.0, log10((double)P[b] / ((double)ref[b] + 1e-30)));
    nov_lo /= lo_idx_.size();
    nov_hi /= hi_idx_.size();
    // floor update AFTER scoring
    for (int b = 0; b < nb; b++) {
        double a = P[b] > floor_[b] ? a_up_ : a_down_;
        floor_[b] += (float)(a * ((double)P[b] - floor_[b]));
    }
    double mlo, ilo, mhi, ihi;
    bool okl = q_lo_.push(nov_lo, mlo, ilo);
    bool okh = q_hi_.push(nov_hi, mhi, ihi);
    double zlo = 0.0, zhi = 0.0;
    if (okl && okh) {
        zlo = (nov_lo - mlo) / std::max(ilo / IQRN, spread_lo_);
        zhi = (nov_hi - mhi) / std::max(ihi / IQRN, spread_hi_);
    }
    bool fired = frame >= burn_in_ && zhi > z_thr_ && zlo > z_thump_min_ && frame - last_fire_ > min_gap_;
    if (fired) last_fire_ = frame;
    frame++;
    if (zhi_out) *zhi_out = zhi;
    if (zlo_out) *zlo_out = zlo;
    return fired;
}

double HitDetector::low_lift_db(const float* P) const {
    double s = 0.0, f = 0.0;
    for (int b : lo_idx_) { s += P[b] + 1e-30; f += floor_[b] + 1e-30; }
    return 10.0 * log10(s / f);
}

int HitDetector::classify(double strength) {
    if (strength > strength_max_) strength_max_ = strength;
    double rel = strength - strength_max_;
    if (rel >= -8.0) return 2;    // deep
    if (rel >= -16.0) return 1;   // medium
    return 0;                     // ghost
}

// ---- HitDetectStage ----

void HitDetectStage::init(int sr, int channels) {
    sr_ = sr; channels_ = channels;
    det_.reset(new HitDetector(sr));
    win_ = dsp::hann_symmetric(det_->Nf);
    frame_buf_.assign(det_->Nf, 0.0f);
    delay_line_.assign(channels, std::vector<float>(det_->Nf, 0.0f));
    env_filt_.reset(new dsp::SosFilter(dsp::butter_bandpass(4, 2000.0, 8000.0, sr)));
    env_a_ = 1.0 - exp(-1.0 / (0.001 * sr));
    env_state_ = 0.0;
    // (1ns-71) keep refine_back + 2048 envelope samples across history
    // shifts so the refine window [t_frame_end - refine_back, t_frame_end)
    // never clamps at t0_: onset refine is independent of the block schedule.
    env_keep_ = 2048 + det_->refine_back;
    envh_.assign(env_keep_ + (det_->Nf + (int)(0.1 * sr) + 4096) + 2048, 0.0f);
    t0_ = 0; clock_ = 0;
    dets_.clear();
    dets_.reserve(kMaxDetections);
}

void HitDetectStage::prepare(int64_t block_frames) {
    det_sig_.assign(block_frames, 0.0f);
    bp_.assign(block_frames, 0.0f);
    env_.assign(block_frames, 0.0f);
    x_.assign(det_->Nf + block_frames, 0.0f);
    fr_.assign(det_->Nf, 0.0f);
    spec_.assign(det_->Nf / 2 + 1, {0.f, 0.f});
    P_.assign(det_->Nf / 2 + 1, 0.0f);
    merged_.assign(det_->Nf + block_frames, 0.0f);
}

void HitDetectStage::process_block(std::vector<std::vector<float>>& ch, const BlockContext& ctx) {
    int64_t n = ch[0].size();
    int Nf = det_->Nf, hp = det_->hp;
    if (n > (int64_t)det_sig_.size()) prepare(n);   // standalone misuse only; the chain enforces maxBlockFrames
    // detection signal: mean of reference (or input) channels
    const std::vector<std::vector<float>>& src = ctx.reference ? *ctx.reference : ch;
    float* det_sig = det_sig_.data();
    for (int64_t i = 0; i < n; i++) {
        double a = 0.0;
        for (int c = 0; c < channels_; c++) a += src[c][i];
        det_sig[i] = (float)(a / channels_);
    }
    // causal bandpass envelope for onset refinement
    float* bp = bp_.data();
    env_filt_->process_block(det_sig, bp, (int)n);
    float* env = env_.data();
    double s = env_state_;
    for (int64_t i = 0; i < n; i++) { s += env_a_ * ((double)std::fabs(bp[i]) - s); env[i] = (float)s; }
    env_state_ = s;
    // env history shift/append
    int64_t need = clock_ + n - t0_;
    if (need + 2048 > (int64_t)envh_.size()) {
        int64_t shift = clock_ - env_keep_ - t0_;
        if (shift > 0) {
            std::memmove(envh_.data(), envh_.data() + shift, sizeof(float) * (envh_.size() - shift));
            std::memset(envh_.data() + (envh_.size() - shift), 0, sizeof(float) * shift);
            t0_ += shift;
        }
    }
    std::memcpy(envh_.data() + (clock_ - t0_), env, sizeof(float) * n);
    // frame loop
    float* x = x_.data();
    std::memcpy(x, frame_buf_.data(), sizeof(float) * Nf);
    std::memcpy(x + Nf, det_sig, sizeof(float) * n);
    // (1ns-67) The frame grid locks to the stream, not to block
    // boundaries: frames end at absolute positions g == 0 (mod hp).
    // off = samples from this block's start to the first unprocessed
    // grid point; clock_ % hp is the remainder carry across blocks (the
    // carried samples live in frame_buf_: no new state, no allocation).
    // When every block is a multiple of hp, clock_ % hp == 0 at each
    // block and off == hp, reproducing the rev8 frame sequence exactly.
    int64_t off = hp - clock_ % hp;
    int64_t steps = n >= off ? 1 + (n - off) / hp : 0;
    int nb = Nf / 2 + 1;
    float* fr = fr_.data();
    std::complex<float>* spec = spec_.data();
    float* P = P_.data();
    for (int64_t si = 0; si < steps; si++) {
        int64_t fe = off + si * hp;
        for (int k = 0; k < Nf; k++) fr[k] = x[fe + k] * win_[k];
        fft_.rfft(fr, spec);
        for (int b = 0; b < nb; b++) P[b] = std::norm(spec[b]);
        bool fired = det_->process_frame(P);
        if (fired) {
            int64_t t_frame_end = clock_ + fe;
            int64_t a = std::max(t0_, t_frame_end - det_->refine_back);
            int64_t j0 = a - t0_, j1 = t_frame_end - t0_;
            int64_t t_on = t_frame_end;
            if (j1 - j0 >= 8) {
                double best = -1e30; int64_t bi = 0;
                for (int64_t j = j0 + 1; j < j1; j++) {
                    double d = (double)envh_[j] - envh_[j - 1];
                    if (d > best) { best = d; bi = j; }
                }
                t_on = a + (bi - j0);     // a + 1 + argmax(diff), diff[k]=env[j0+k+1]-env[j0+k]
            }
            double strength = det_->low_lift_db(P);
            int klass = det_->classify(strength);
            push_detection(dets_, {(double)t_on / sr_, strength, klass});
        }
    }
    std::memcpy(frame_buf_.data(), x + n, sizeof(float) * Nf);
    // audio: delay by Nf
    float* merged = merged_.data();
    for (int c = 0; c < channels_; c++) {
        std::memcpy(merged, delay_line_[c].data(), sizeof(float) * det_->Nf);
        std::memcpy(merged + det_->Nf, ch[c].data(), sizeof(float) * n);
        std::memcpy(ch[c].data(), merged, sizeof(float) * n);
        std::memcpy(delay_line_[c].data(), merged + n, sizeof(float) * det_->Nf);
    }
    clock_ += n;
}

} // namespace hushu::stages
