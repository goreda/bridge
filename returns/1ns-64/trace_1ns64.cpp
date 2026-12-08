// 1ns-64(b): unit-level replica of HitDetectStage::process_block (rev7,
// src/stages/hit_detect.cpp:142-211) with per-frame gate logging. The logic is
// copied verbatim; only logging was added. No src change.
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <vector>
#include <algorithm>
#include <sstream>
#include <string>
#include <map>
#include <unordered_map>
#include <functional>
#include <stdexcept>
#include <memory>
#define private public
#define protected public
#include "/tmp/rt64/rev7/src/stages/hit_detect.cpp"
#undef private
#undef protected
#include "/tmp/rt62/signal_58_sr.hpp"
using namespace hushu;
using namespace hushu::stages;

int main(int argc, char** argv) {
    // argv: SR BLK frames.csv summary.log
    int sr = atoi(argv[1]);
    int blk = atoi(argv[2]);
    FILE* fc = fopen(argv[3], "w");
    FILE* fl = fopen(argv[4], "w");
    fprintf(fc, "t_frame_end,zhi,zlo,mhi,ihi,mlo,ilo,fired,min_gap_ok,burn_ok\n");
    std::vector<float> hiss, ref; std::vector<int64_t> T;
    build_signal_58_sr(0, sr, hiss, ref, T);   // ghost class
    int64_t N = ref.size();

    HitDetectStage st;
    st.init(sr, 1);
    st.prepare(blk);
    auto* det = st.det_.get();
    const int Nf = det->Nf, hp = det->hp;
    const int nb = Nf / 2 + 1;

    // window of interest for frame-level logging: hits 5..7 +/- 0.15 s
    std::vector<double> hwin = {(double)T[5] / sr, (double)T[6] / sr, (double)T[7] / sr};

    for (int64_t p = 0; p < N; p += blk) {
        int64_t n = std::min<int64_t>(blk, N - p);
        // ---- verbatim replica of process_block (mono, no reference) ----
        float* det_sig = st.det_sig_.data();
        for (int64_t i = 0; i < n; i++) det_sig[i] = ref[p + i];
        float* bp = st.bp_.data();
        st.env_filt_->process_block(det_sig, bp, (int)n);
        float* env = st.env_.data();
        double s = st.env_state_;
        for (int64_t i = 0; i < n; i++) { s += st.env_a_ * ((double)std::fabs(bp[i]) - s); env[i] = (float)s; }
        st.env_state_ = s;
        int64_t need = st.clock_ + n - st.t0_;
        if (need + 2048 > (int64_t)st.envh_.size()) {
            int64_t shift = st.clock_ - st.t0_;
            if (shift > 0) {
                std::memmove(st.envh_.data(), st.envh_.data() + shift, sizeof(float) * (st.envh_.size() - shift));
                std::memset(st.envh_.data() + (st.envh_.size() - shift), 0, sizeof(float) * shift);
                st.t0_ += shift;
            }
        }
        std::memcpy(st.envh_.data() + (st.clock_ - st.t0_), env, sizeof(float) * n);
        float* x = st.x_.data();
        std::memcpy(x, st.frame_buf_.data(), sizeof(float) * Nf);
        std::memcpy(x + Nf, det_sig, sizeof(float) * n);
        int64_t steps = n / hp;
        float* fr = st.fr_.data();
        std::complex<float>* spec = st.spec_.data();
        float* P = st.P_.data();
        for (int64_t si = 1; si <= steps; si++) {
            for (int k = 0; k < Nf; k++) fr[k] = x[si * hp + k] * st.win_[k];
            st.fft_.rfft(fr, spec);
            for (int b = 0; b < nb; b++) P[b] = std::norm(spec[b]);
            int64_t t_frame_end = st.clock_ + si * hp;
            double zhi = 0, zlo = 0;
            int64_t last_fire_before = det->last_fire_;
            bool fired = det->process_frame(P, &zhi, &zlo);
            // recover the TrailQ stats that produced these z (post-push state)
            double mhi = 0, ihi = 0, mlo = 0, ilo = 0;
            {
                auto& q = det->q_hi_; size_t m = q.sorted_.size();
                if (m >= 20) { mhi = q.sorted_[m / 2]; ihi = q.sorted_[(size_t)(m * 0.75)] - q.sorted_[(size_t)(m * 0.25)]; }
                auto& q2 = det->q_lo_; size_t m2 = q2.sorted_.size();
                if (m2 >= 20) { mlo = q2.sorted_[m2 / 2]; ilo = q2.sorted_[(size_t)(m2 * 0.75)] - q2.sorted_[(size_t)(m2 * 0.25)]; }
            }
            double tt = (double)t_frame_end / sr;
            bool near = false;
            for (double h : hwin) if (tt >= h - 0.15 && tt <= h + 0.15) near = true;
            if (near)
                fprintf(fc, "%lld,%.6f,%.6f,%.8f,%.8f,%.8f,%.8f,%d,%d,%d\n",
                        (long long)t_frame_end, zhi, zlo, mhi, ihi, mlo, ilo, (int)fired,
                        (int)(det->frame - 1 - last_fire_before > det->min_gap_),
                        (int)(det->frame - 1 >= det->burn_in_));
            if (fired) {
                int64_t a = std::max(st.t0_, t_frame_end - det->refine_back);
                int64_t j0 = a - st.t0_, j1 = t_frame_end - st.t0_;
                int64_t t_on = t_frame_end;
                if (j1 - j0 >= 8) {
                    double best = -1e30; int64_t bi = 0;
                    for (int64_t j = j0 + 1; j < j1; j++) {
                        double d = (double)st.envh_[j] - st.envh_[j - 1];
                        if (d > best) { best = d; bi = j; }
                    }
                    t_on = a + (bi - j0);
                }
                double strength = det->low_lift_db(P);
                int klass = det->classify(strength);
                fprintf(fl, "FIRE t_frame_end=%lld t_on=%lld (%.6f s) strength=%.3f klass=%d zhi=%.3f zlo=%.3f\n",
                        (long long)t_frame_end, (long long)t_on, (double)t_on / sr, strength, klass, zhi, zlo);
            }
        }
        std::memcpy(st.frame_buf_.data(), x + n, sizeof(float) * Nf);
        st.clock_ += n;
        // (audio delay path omitted: does not affect detection)
    }
    fprintf(fl, "sr=%d blk=%d gates: z_thr_=%.2f z_thump_min_=%.2f burn_in_=%d min_gap_=%d refine_back=%d qwin=%d spread_lo=%.5f spread_hi=%.5f lo_bins=%zu hi_bins=%zu\n",
            sr, blk, det->z_thr_, det->z_thump_min_, det->burn_in_, det->min_gap_, det->refine_back,
            (int)det->q_lo_.win_, det->spread_lo_, det->spread_hi_, det->lo_idx_.size(), det->hi_idx_.size());
    fclose(fc); fclose(fl);
    printf("trace done sr=%d blk=%d\n", sr, blk);
    return 0;
}
