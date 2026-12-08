// 1ns-55 item (d1): pre_ms larger than ~11.4 ms. The bump starts at
// t_on - pre_ms. The stage has already emitted everything before
// (block_start - 2048). A bump head earlier than that lands in emitted
// samples and is lost. Probe drives the stage directly with processed =
// 0.5 * reference so the correction is non-zero. Prints, exits 0.
#include "core/registry.hpp"
#include "dsp/filters.hpp"
#include "probe_common.hpp"
#include <algorithm>
#include <cstdio>
using namespace std;
namespace hushu { void register_builtin_stages(Registry&); }
int main() {
    hushu::register_builtin_stages(hushu::Registry::instance());
    const int sr = 44100;
    vector<pair<double,double>> hits = {{1.0, 1.0}, {1.5, 0.3}, {2.0, 1.0}, {2.5, 0.15}, {3.0, 0.6}, {3.5, 1.0}, {4.0, 1.0}};
    vector<float> x = probe_signal(sr, 5.0, hits);
    int n = (int)x.size();
    auto sos = hushu::dsp::butter_bandpass(4, 2000.0, 8000.0, sr);
    hushu::dsp::SosFilter f(sos);
    vector<float> bp(n);
    f.process_block(x.data(), bp.data(), n);
    printf("pre_ms, block, detections, bump_heads_in_emitted_samples, worst_margin_samples, out_vs_expected_max_abs, out_vs_expected_nsamples>1e-6\n");
    int any_lost_gt = 0, lost_le = 0;
    for (double pre : {5.0, 10.0, 11.0, 11.4, 12.0, 15.0, 20.0, 30.0, 40.0})
        for (int blk : {128, 441, 1024}) {
            hushu::ParamMap pm; pm["pre_ms"] = to_string(pre);
            auto st = hushu::Registry::instance().create("transient_restore_hd", pm);
            st->init(sr, 1);
            int preS = (int)(pre / 1000.0 * sr);
            vector<float> y(n, 0.0f);
            size_t seen = 0; int lost = 0; double worst = 1e18;
            vector<double> tons;
            for (int pos = 0; pos + blk <= n; pos += blk) {
                vector<vector<float>> ch(1, vector<float>(blk));
                vector<vector<float>> ref(1, vector<float>(blk));
                for (int i = 0; i < blk; i++) { ref[0][i] = x[pos + i]; ch[0][i] = 0.5f * x[pos + i]; }
                hushu::BlockContext ctx; ctx.sr = sr; ctx.channels = 1; ctx.reference = &ref;
                st->process_block(ch, ctx);
                for (int i = 0; i < blk; i++) { long j = (long)pos + i - 2048; if (j >= 0) y[j] = ch[0][i]; }
                auto& d = st->detections();
                for (; seen < d.size(); seen++) {
                    double ton = d[seen].time_s * sr; tons.push_back(ton);
                    double margin = (ton - preS) - (pos - 2048);
                    worst = min(worst, margin);
                    if (margin < 0) lost++;
                }
            }
            // expected output from detections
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
            printf("%.1f, %d, %zu, %d, %.0f, %.4g, %ld\n", pre, blk, tons.size(), lost, worst, mx, bad);
            if (pre > 11.4 && lost > 0) any_lost_gt++;
            if (pre <= 11.4 && lost > 0) lost_le++;
        }
    printf("VERDICT item d1: %s (configs with pre_ms>11.4 and lost bump heads: %d; configs with pre_ms<=11.4 and lost heads: %d)\n",
           any_lost_gt ? "CONFIRMED" : "NOT CONFIRMED", any_lost_gt, lost_le);
}
