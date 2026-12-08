// 1ns-55 item (c): is TR's (reference - output) aligned inside a
// hit_detect;transient_restore_hd chain? Probe, prints a verdict, exits 0.
// With NO processing between input and TR, an aligned TR has ref==out, so
// the added correction is zero and output == input delayed by the chain
// delay, exactly. Any residual is misalignment.
#include "../../include/hushu/hushu.h"
#include "probe_common.hpp"
#include <algorithm>
#include <cstdio>
using namespace std;
static vector<float> run(const char* cfg, const vector<float>& x, int sr, int blk, int64_t* delay) {
    hushu_chain_t* c = hushu_chain_create(cfg, sr, 1, blk);
    if (!c) { printf("create failed: %s\n", cfg); exit(2); }
    *delay = hushu_chain_delay_frames(c);
    vector<float> y = x; y.resize(x.size() + 8192, 0.0f);
    for (size_t p = 0; p < y.size(); p += blk) hushu_chain_process(c, y.data() + p, min<size_t>(blk, y.size() - p));
    hushu_chain_destroy(c);
    return y;
}
int main() {
    const int sr = 44100, blk = 512;
    vector<pair<double,double>> hits = {{1.0, 1.0}, {2.0, 1.0}, {3.0, 0.6}, {4.0, 1.0}};
    vector<float> x = probe_signal(sr, 5.0, hits);
    struct R { const char* cfg; } cfgs[] = {{"transient_restore_hd"}, {"hit_detect;transient_restore_hd"}};
    double maxres[2], xmax = 0;
    for (float v : x) xmax = max(xmax, (double)fabs(v));
    for (int k = 0; k < 2; k++) {
        int64_t d; vector<float> y = run(cfgs[k].cfg, x, sr, blk, &d);
        double m = 0, e = 0; int64_t cnt = 0, nbad = 0;
        for (size_t i = 0; i + d < y.size() && i < x.size(); i++) {
            double r = fabs((double)y[i + d] - x[i]);
            m = max(m, r); e += r * r; cnt++; if (r > 1e-6) nbad++;
        }
        maxres[k] = m;
        printf("chain \"%s\": delay=%lld frames, max |out[i+d]-in[i]|=%.6g (input peak %.4g), rms=%.4g, samples>1e-6: %lld of %lld\n",
               cfgs[k].cfg, (long long)d, m, xmax, sqrt(e / cnt), (long long)nbad, (long long)cnt);
    }
    bool confirmed = maxres[1] > 1e-4 && maxres[0] < 1e-6;
    printf("VERDICT item c: %s (standalone TR residual %.3g, hit_detect;TR residual %.3g)\n",
           confirmed ? "CONFIRMED (reference misaligned by the hit_detect delay)" : "NOT CONFIRMED", maxres[0], maxres[1]);
    return 0;
}
