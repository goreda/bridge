// 1ns-59 item (b): the 1ns-55 (d1) probe method run on the 1ns-58 signal.
// Method verbatim from 1ns-55 probe_pre_ms.cpp: processed = 0.5 * reference,
// so the correction is nonzero everywhere; margin per detection
// (t_on - pre) - (block_start - 2048), negative = bump head landed in
// already-emitted samples; output vs detection-built expectation.
// Only the signal changes: the 1ns-58 matrix signal per class (signal_1ns58.hpp).
// Env SIGNAL55=1 runs the original 1ns-55 fixture instead (verification mode).
#include "core/registry.hpp"
#include "dsp/filters.hpp"
#include "probe_common.hpp"
#include "signal_1ns58.hpp"
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cmath>
using namespace std;
namespace hushu { void register_builtin_stages(Registry&); }
int main(int argc, char** argv) {
    const char* cellpath = argc > 1 ? argv[1] : "b55_cells.csv";
    const char* hitspath = argc > 2 ? argv[2] : "b55_hits.csv";
    hushu::register_builtin_stages(hushu::Registry::instance());
    const int sr = 44100;
    FILE* fc = fopen(cellpath, "w");
    FILE* fh = fopen(hitspath, "w");
    fprintf(fc, "class,block,pre_ms,detections,test_detections,hits_margin_negative_matched,hits_margin_negative_all,worst_margin_all,worst_margin_matched,out_vs_expected_max_abs,out_vs_expected_nsamples_gt_1e-6\n");
    fprintf(fh, "class,block,pre_ms,hit,onset_abs,detected,t_on_minus_onset,margin_samples\n");
    const char* cname[] = {"ghost", "medium", "deep"};
    for (int cls = 0; cls < 3; cls++) {
        vector<float> x;
        vector<int64_t> T;
        if (getenv("SIGNAL55")) {
            x = probe_signal(sr, 5.0, {{1.0, 1.0}, {1.5, 0.3}, {2.0, 1.0}, {2.5, 0.15}, {3.0, 0.6}, {3.5, 1.0}, {4.0, 1.0}});
            for (double t : {1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0}) T.push_back((int64_t)(t * sr));
        } else {
            vector<float> hiss;
            build_signal_58(cls, hiss, x, T);
        }
        int n = (int)x.size();
        auto sos = hushu::dsp::butter_bandpass(4, 2000.0, 8000.0, sr);
        hushu::dsp::SosFilter f(sos);
        vector<float> bp(n);
        f.process_block(x.data(), bp.data(), n);
        for (double pre : {5.0, 10.0, 12.0, 15.0, 20.0, 25.0, 30.0, 40.0, 50.0})
            for (int blk : {128, 441, 1024}) {
                hushu::ParamMap pm; pm["pre_ms"] = to_string(pre);
                auto st = hushu::Registry::instance().create("transient_restore_hd", pm);
                st->init(sr, 1);
                int preS = (int)(pre / 1000.0 * sr);
                vector<float> y(n, 0.0f);
                size_t seen = 0;
                vector<double> tons, margins;
                for (int pos = 0; pos + blk <= n; pos += blk) {
                    vector<vector<float>> ch(1, vector<float>(blk));
                    vector<vector<float>> ref(1, vector<float>(blk));
                    for (int i = 0; i < blk; i++) { ref[0][i] = x[pos + i]; ch[0][i] = 0.5f * x[pos + i]; }
                    hushu::BlockContext ctx; ctx.sr = sr; ctx.channels = 1; ctx.reference = &ref;
                    st->process_block(ch, ctx);
                    for (int i = 0; i < blk; i++) { long j = (long)pos + i - 2048; if (j >= 0) y[j] = ch[0][i]; }
                    auto& d = st->detections();
                    for (; seen < d.size(); seen++) {
                        double ton = d[seen].time_s * sr;
                        tons.push_back(ton);
                        margins.push_back((ton - preS) - (pos - 2048));
                    }
                }
                // expected output from detections (1ns-55 model, verbatim)
                int ramp = (int)(0.002 * sr), hold = (int)(8.0 / 1000 * sr), rel = (int)(10.0 / 1000 * sr);
                vector<float> bump(preS + hold + rel, 1.0f);
                for (int i = 0; i < ramp; i++) bump[i] = (float)i / (ramp - 1);
                for (int i = 0; i < rel; i++) bump[preS + hold + i] = 1.0f - (float)i / (rel - 1);
                vector<float> wh(n, 0.0f);
                for (double t : tons) { long s = (long)t - preS; for (size_t k = 0; k < bump.size(); k++) { long j = s + k; if (j >= 0 && j < n) wh[j] = max(wh[j], bump[k]); } }
                double mx = 0; long bad = 0; long lim = (long)(n / blk) * blk - 2048;
                for (long j = 0; j < lim; j++) {
                    double e = 0.5 * x[j] + wh[j] * 0.5 * bp[j];
                    double r = fabs(e - y[j]); mx = max(mx, r); if (r > 1e-6) bad++;
                }
                // per test-hit margin (skip the priming hit at index 0 for the 58 signal)
                int nh = getenv("SIGNAL55") ? (int)T.size() : (int)T.size() - 1;
                int nmn = 0, tdet = 0; double worst = 1e18;
                // 1ns-55 counted every detection; here: every non-prime one
                int nmn_all = 0; double worst_all = 1e18;
                for (size_t k = 0; k < tons.size(); k++) {
                    if (!getenv("SIGNAL55") && fabs(tons[k] - 44160) < 3000) continue;
                    if (margins[k] < 0) nmn_all++;
                    worst_all = min(worst_all, margins[k]);
                }
                for (int hi = 0; hi < nh; hi++) {
                    int64_t t0 = T[getenv("SIGNAL55") ? hi : hi + 1];
                    bool det = false; double ton = 0, mg = 0;
                    for (size_t k = 0; k < tons.size(); k++)
                        if (tons[k] >= t0 - 1600 && tons[k] <= t0 + 3000) { det = true; ton = tons[k]; mg = margins[k]; break; }
                    if (det) { tdet++; if (mg < 0) nmn++; worst = min(worst, mg); }
                    fprintf(fh, "%s,%d,%g,%d,%lld,%d,%.0f,%.0f\n", cname[cls], blk, pre, hi, (long long)t0, det ? 1 : 0, det ? ton - t0 : 0.0, det ? mg : 0.0);
                }
                fprintf(fc, "%s,%d,%g,%zu,%d,%d,%d,%.0f,%.0f,%.4g,%ld\n", cname[cls], blk, pre, tons.size(), tdet, nmn, nmn_all,
                        worst_all == 1e18 ? 0.0 : worst_all, worst == 1e18 ? 0.0 : worst, mx, bad);
            }
    }
    fclose(fc); fclose(fh);
    return 0;
}
