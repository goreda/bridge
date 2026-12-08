// 1ns-62 (a): the 1ns-58/1ns-59 split probe at a configurable sample rate.
// Measures the default pre_ms 10 and a sweep at SR (env, default 44100):
// per hit, pre-roll lost samples (expected bump weight above emitted weight
// before the true onset), head lost samples (1ns-58 definition), the 1ns-55
// margin, and t_on - clock_ (detection position inside its block). Blocks
// 128, 441, 1024, 8192. Builds against the rev5 tree (rev6 refuses pre 10 at
// high rates at create; the DSP is identical - the guard only gates create).
#include <vector>
#include <complex>
#include <memory>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <algorithm>
#include <string>
#include <sstream>
#include <cstdint>
#define private public
#define protected public
#include "/tmp/rt61/orig/src/stages/transient_restore_hd.cpp" // rev5 tree (see build log)
#undef private
#undef protected
#include "signal_58_sr.hpp"
using namespace std;
using namespace hushu;

int main(int argc, char** argv) {
    const int SR = argc > 1 ? atoi(argv[1]) : 44100;
    const char* cellpath = argc > 2 ? argv[2] : "sr_cells.csv";
    const char* hitspath = argc > 3 ? argv[3] : "sr_hits.csv";
    vector<double> pres = {0, 5, 10, 15, 20, 30, 50};
    if (const char* pe_ = getenv("PRES")) { pres.clear(); stringstream ss_(pe_); string t_; while (getline(ss_, t_, ',')) pres.push_back(atof(t_.c_str())); }
    const int blks[] = {128, 441, 1024, 8192};
    const char* cname[] = {"ghost", "medium", "deep"};
    const int NH = 8;
    const int64_t N = 8 * (int64_t)SR;
    const int64_t HITLEN = (int64_t)(0.05 * SR);
    const int64_t BUMPWIN = (int64_t)(0.018 * SR);
    FILE* fc = fopen(cellpath, "w");
    FILE* fh = fopen(hitspath, "w");
    fprintf(fc, "sr,class,block,pre_ms,pre_samples,hits,detected,hits_lost_preroll,worst_preroll_samples,worst_preroll_db,hits_lost_head,worst_head_samples,worst_head_db,hits_margin_negative,worst_margin_samples,min_ton_minus_clock\n");
    fprintf(fh, "sr,class,block,pre_ms,hit,onset_abs,detected,t_on_minus_onset,margin_samples,ton_minus_clock,preroll_samples,preroll_db,head_samples,head_db\n");
    for (int cls = 0; cls < 3; cls++) {
        vector<float> hiss, ref;
        vector<int64_t> T;
        build_signal_58_sr(cls, SR, hiss, ref, T);
        auto sos = dsp::butter_bandpass(4, 2000.0, 8000.0, SR);
        dsp::SosFilter f1(sos), f2(sos);
        vector<float> dd(N), bref(N), bproc(N);
        f1.process_block(ref.data(), bref.data(), N);
        f2.process_block(hiss.data(), bproc.data(), N);
        for (int64_t i = 0; i < N; i++) dd[i] = bref[i] - bproc[i];
        for (double pre : pres) for (int blk : blks) {
            auto st = stages::make_transient_restore_hd(2000.0, 8000.0, pre, 8.0, 10.0);
            st->init(SR, 1);
            st->prepare(blk);
            auto* tr = static_cast<stages::TransientRestoreHD*>(st.get());
            const int preS = (int)(pre / 1000.0 * SR);
            vector<float> y(N, 0.0f), w(N, 0.0f);
            vector<double> det_ton, det_margin, det_tmc;
            size_t seen = 0;
            for (int64_t p = 0; p < N; p += blk) {
                int n = (int)min<int64_t>(blk, N - p);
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
                    det_tmc.push_back(ton - p);
                }
            }
            int nd = 0, nlp = 0, nlh = 0, nmn = 0;
            int worst_ps = 0, worst_hs = 0;
            double worst_pd = -1e9, worst_hd = -1e9, worst_m = 1e18, min_tmc = 1e18;
            for (int hi = 1; hi <= NH; hi++) {
                int64_t t0 = T[hi];
                bool det = false; double ton = 0, margin = 0, tmc = 0;
                double w0 = 1600 * SR / 44100.0, w1 = 3000 * SR / 44100.0;
                for (size_t k = 0; k < det_ton.size(); k++)
                    if (det_ton[k] >= t0 - w0 && det_ton[k] <= t0 + w1) { det = true; ton = det_ton[k]; margin = det_margin[k]; tmc = det_tmc[k]; break; }
                if (det) { nd++; if (margin < 0) nmn++; worst_m = min(worst_m, margin); min_tmc = min(min_tmc, tmc); }
                int ls_h = 0;
                if (!det) ls_h = (int)HITLEN;
                else { int64_t t = t0; while (t < t0 + HITLEN && w[t] < 0.999f) t++; ls_h = (int)(t - t0); }
                int ls_p = 0;
                double Eb = 0, El_h = 0, El_p = 0;
                for (int64_t i = 0; i < BUMPWIN; i++) { double dv = dd[t0 + i]; Eb += dv * dv; }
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
                    ls_p = preS;
                    for (int64_t a = t0 - preS; a < t0; a++) { if (a < 0) continue; double dv = dd[a]; El_p += dv * dv; }
                }
                for (int64_t i = 0; i < BUMPWIN && i < ls_h; i++) { double dv = (1.0 - w[t0 + i]) * dd[t0 + i]; El_h += dv * dv; }
                double pdb = El_p > 0 ? 10 * log10(El_p / Eb) : -999.0;
                double hdb = El_h > 0 ? 10 * log10(El_h / Eb) : -999.0;
                fprintf(fh, "%d,%s,%d,%g,%d,%lld,%d,%.0f,%.0f,%.0f,%d,%.2f,%d,%.2f\n",
                        SR, cname[cls], blk, pre, hi, (long long)t0, det ? 1 : 0,
                        det ? ton - t0 : 0.0, det ? margin : 0.0, det ? tmc : 0.0, ls_p, pdb, ls_h, hdb);
                if (ls_p > 0) nlp++;
                if (ls_h > 0) nlh++;
                worst_ps = max(worst_ps, ls_p); worst_pd = max(worst_pd, pdb);
                worst_hs = max(worst_hs, ls_h); worst_hd = max(worst_hd, hdb);
            }
            fprintf(fc, "%d,%s,%d,%g,%d,%d,%d,%d,%d,%.2f,%d,%d,%.2f,%d,%.0f,%.0f\n",
                    SR, cname[cls], blk, pre, preS, NH, nd, nlp, worst_ps, worst_pd, nlh, worst_hs, worst_hd, nmn,
                    worst_m == 1e18 ? 0.0 : worst_m, min_tmc == 1e18 ? 0.0 : min_tmc);
        }
    }
    fclose(fc); fclose(fh);
    return 0;
}
