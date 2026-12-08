// 1ns-59 item (a): the 1ns-58 pre_ms head-loss matrix rerun with the loss
// split into pre-roll (samples before the true onset) and head (at/after it).
//
// Mechanism split, from the stage source: when a detection fires during a
// block starting at clock_, the bump is written into the weight history at
// [t_on - pre, ...). Samples before the block's emission horizon
// (clock_ - 2048) were already emitted; writes there are dead, that part of
// the correction is lost. Since the horizon always stays >= 632 samples
// before the refined onset (2048 lookahead - 1544 refine_back + 128 hop),
// this clip can only eat pre-roll. The 1ns-58 metric (samples from the true
// onset until applied w >= 0.999) only sees post-onset loss, which at small
// pre comes from a different mechanism (pre shorter than detection lag plus
// the 88-sample ramp).
//
// Per hit and cell this probe reports both:
//   pre-roll: samples in [t_on_det - pre, true_onset) where the expected
//             bump weight (from the detections, stage's own bump shape)
//             exceeds the emitted weight by > 1e-3, and the lost energy
//             sum(((w_exp - w_emit) * d)^2) in dB of the 18 ms bump window
//   head:     the 1ns-58 definition, unchanged: samples from the true onset
//             until emitted w >= 0.999, energy in dB of the same window
// plus the 1ns-55 margin per detection ((t_on - pre) - (block_start - 2048);
// negative = bump head landed in emitted samples).
//
// Signal: the exact 1ns-58 signal (signal_1ns58.hpp). Measurement only.
#include <vector>
#include <complex>
#include <memory>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <algorithm>
#include <string>
#include <sstream>
#include <cstdint>
#define private public
#define protected public
#include "work/src/stages/transient_restore_hd.cpp"
#undef private
#undef protected
#include "signal_1ns58.hpp"
using namespace std;
using namespace hushu;
static const int SR = 44100;

int main(int argc, char** argv) {
    const char* cellpath = argc > 1 ? argv[1] : "split_cells.csv";
    const char* hitspath = argc > 2 ? argv[2] : "split_hits.csv";
    vector<double> pres = {5, 10, 12, 15, 20, 25, 30, 40, 50}; // 5,10 added for item (c)
    if (const char* pe_ = getenv("PRES")) { pres.clear(); stringstream ss_(pe_); string t_; while (getline(ss_, t_, ',')) pres.push_back(atof(t_.c_str())); }
    const int blks[] = {128, 441, 1024};
    const char* cname[] = {"ghost", "medium", "deep"};
    const int NH = 8;
    const int N = 8 * SR;
    const int HITLEN = (int)(0.05 * SR);
    const int BUMPWIN = (int)(0.018 * SR);
    FILE* fc = fopen(cellpath, "w");
    FILE* fh = fopen(hitspath, "w");
    fprintf(fc, "class,block,pre_ms,pre_samples,hits,detected,hits_lost_preroll,worst_preroll_samples,worst_preroll_db,hits_lost_head,worst_head_samples,worst_head_db,hits_margin_negative,worst_margin_samples,wrong_class_hits,det_all_nonprime,det_margin_negative_all,worst_margin_all\n");
    fprintf(fh, "class,block,pre_ms,hit,onset_abs,onset_mod128,detected,t_on_minus_onset,det_class,margin_samples,preroll_samples,preroll_db,head_samples,head_db\n");
    for (int cls = 0; cls < 3; cls++) {
        vector<float> hiss, ref;
        vector<int64_t> T;
        build_signal_58(cls, hiss, ref, T);
        // ideal correction d = bp(ref) - bp(hiss), whole-file (matches the
        // stage's continuous per-block filtering, verified in 1ns-58)
        auto sos = dsp::butter_bandpass(4, 2000.0, 8000.0, SR);
        dsp::SosFilter f1(sos), f2(sos);
        vector<float> dd(N), bref(N), bproc(N);
        f1.process_block(ref.data(), bref.data(), N);
        f2.process_block(hiss.data(), bproc.data(), N);
        for (int i = 0; i < N; i++) dd[i] = bref[i] - bproc[i];
        for (double pre : pres) for (int blk : blks) {
            auto st = stages::make_transient_restore_hd(2000.0, 8000.0, pre, 8.0, 10.0);
            st->init(SR, 1);
            st->prepare(blk);
            auto* tr = static_cast<stages::TransientRestoreHD*>(st.get());
            const int preS = (int)(pre / 1000.0 * SR);
            vector<float> y(N, 0.0f), w(N, 0.0f);
            // per-detection margin (1ns-55 definition), filled as detections appear
            vector<double> det_ton, det_margin;
            size_t seen = 0;
            for (int p = 0; p < N; p += blk) {
                int n = min(blk, N - p);
                vector<vector<float>> ch(1, vector<float>(hiss.begin() + p, hiss.begin() + p + n));
                vector<vector<float>> rb(1, vector<float>(ref.begin() + p, ref.begin() + p + n));
                BlockContext ctx; ctx.sr = SR; ctx.channels = 1; ctx.reference = &rb;
                int64_t clock0 = tr->clock_;
                tr->process_block(ch, ctx);
                int64_t e0 = clock0 - 2048;
                int64_t je = e0 - tr->t0_;
                for (int i = 0; i < n; i++) { int64_t a = e0 + i; if (a >= 0 && a < N) { y[a] = ch[0][i]; if (je + i >= 0) w[a] = tr->wh_[je + i]; } }
                auto& d = tr->detections();
                for (; seen < d.size(); seen++) {
                    double ton = d[seen].time_s * SR;
                    det_ton.push_back(ton);
                    det_margin.push_back((ton - preS) - (p - 2048));
                }
            }
            int nd = 0, nlp = 0, nlh = 0, nmn = 0, wrongc = 0;
            int worst_ps = 0, worst_hs = 0;
            double worst_pd = -1e9, worst_hd = -1e9, worst_m = 1e18;
            // all non-prime detections (1ns-55 counted every detection)
            int det_all = 0, nmn_all = 0; double worst_m_all = 1e18;
            for (size_t k = 0; k < det_ton.size(); k++) {
                if (fabs(det_ton[k] - 44160) < 3000) continue; // priming hit
                det_all++;
                if (det_margin[k] < 0) nmn_all++;
                worst_m_all = min(worst_m_all, det_margin[k]);
            }
            for (int hi = 1; hi <= NH; hi++) {
                int64_t t0 = T[hi];
                bool det = false; double ton = 0, margin = 0; int dc = -1;
                for (size_t k = 0; k < det_ton.size(); k++)
                    if (det_ton[k] >= t0 - 1600 && det_ton[k] <= t0 + 3000) { det = true; ton = det_ton[k]; margin = det_margin[k]; dc = tr->detections()[k].klass; break; }
                if (det) { nd++; if (dc != cls) wrongc++; if (margin < 0) nmn++; worst_m = min(worst_m, margin); }
                // head loss (1ns-58 definition, unchanged)
                int ls_h = 0;
                if (!det) ls_h = HITLEN;
                else { int64_t t = t0; while (t < t0 + HITLEN && w[t] < 0.999f) t++; ls_h = (int)(t - t0); }
                // pre-roll loss: expected bump weight vs emitted weight before onset
                int ls_p = 0;
                double Eb = 0, El_h = 0, El_p = 0;
                for (int i = 0; i < BUMPWIN; i++) { double dv = dd[t0 + i]; Eb += dv * dv; }
                if (det) {
                    int64_t start = (int64_t)llround(ton) - preS;
                    for (int64_t a = start; a < t0; a++) {
                        if (a < 0) continue;
                        size_t k = (size_t)(a - start);
                        float we = k < tr->bump_.size() ? tr->bump_[k] : 0.0f;
                        float df = we - w[a];
                        if (df > 1e-3f) { ls_p++; double dv = df * dd[a]; El_p += dv * dv; }
                    }
                } else {
                    ls_p = preS; // whole pre-roll window lost with the hit
                    for (int64_t a = t0 - preS; a < t0; a++) { if (a < 0) continue; double dv = dd[a]; El_p += dv * dv; }
                }
                for (int i = 0; i < BUMPWIN && i < ls_h; i++) { double dv = (1.0 - w[t0 + i]) * dd[t0 + i]; El_h += dv * dv; }
                double pdb = El_p > 0 ? 10 * log10(El_p / Eb) : -999.0;
                double hdb = El_h > 0 ? 10 * log10(El_h / Eb) : -999.0;
                fprintf(fh, "%s,%d,%g,%d,%lld,%lld,%d,%.0f,%d,%.0f,%d,%.2f,%d,%.2f\n",
                        cname[cls], blk, pre, hi, (long long)t0, (long long)(t0 % 128), det ? 1 : 0,
                        det ? ton - t0 : 0.0, dc, det ? margin : 0.0, ls_p, pdb, ls_h, hdb);
                if (ls_p > 0) nlp++;
                if (ls_h > 0) nlh++;
                worst_ps = max(worst_ps, ls_p); worst_pd = max(worst_pd, pdb);
                worst_hs = max(worst_hs, ls_h); worst_hd = max(worst_hd, hdb);
            }
            fprintf(fc, "%s,%d,%g,%d,%d,%d,%d,%d,%.2f,%d,%d,%.2f,%d,%.0f,%d,%d,%d,%.0f\n",
                    cname[cls], blk, pre, preS, NH, nd, nlp, worst_ps, worst_pd, nlh, worst_hs, worst_hd, nmn,
                    worst_m == 1e18 ? 0.0 : worst_m, wrongc, det_all, nmn_all,
                    worst_m_all == 1e18 ? 0.0 : worst_m_all);
        }
    }
    fclose(fc); fclose(fh);
    return 0;
}
