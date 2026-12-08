// Regression test (1ns-56): in a hit_detect;transient_restore_hd chain the
// reference handed to transient_restore_hd must be the chain input delayed
// by the summed lookahead of the live stages before it (2048), not the
// undelayed input. With no processing between input and TR an aligned TR
// adds nothing, so the chain output equals the input delayed by the total
// lookahead, exactly. Before the fix the max residual was 0.0721 on this
// fixture (4928 of 220500 samples above 1e-6).
#include "hushu/hushu.h"
#include "probe_common.hpp"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>

static int run_chain(const char* cfg, const std::vector<float>& x, int sr, int blk,
                     int64_t* delay, double* maxres, int64_t* nbad, int64_t* cnt) {
    hushu_chain_t* c = hushu_chain_create(cfg, sr, 1, blk);
    if (!c) { fprintf(stderr, "create failed: %s\n", cfg); return 1; }
    *delay = hushu_chain_delay_frames(c);
    std::vector<float> y = x;
    y.resize(x.size() + 8192, 0.0f);
    for (size_t p = 0; p < y.size(); p += blk)
        if (hushu_chain_process(c, y.data() + p, (int64_t)std::min<size_t>(blk, y.size() - p)) != 0) {
            fprintf(stderr, "process failed\n"); return 1;
        }
    hushu_chain_destroy(c);
    double m = 0; int64_t bad = 0, n = 0;
    for (size_t i = 0; i + (size_t)*delay < y.size() && i < x.size(); i++) {
        double r = std::fabs((double)y[i + *delay] - x[i]);
        if (r > m) m = r;
        if (r > 1e-6) bad++;
        n++;
    }
    *maxres = m; *nbad = bad; *cnt = n;
    return 0;
}

int main() {
    const int sr = 44100, blk = 512;
    std::vector<std::pair<double,double>> hits = {{1.0, 1.0}, {2.0, 1.0}, {3.0, 0.6}, {4.0, 1.0}};
    std::vector<float> x = probe_signal(sr, 5.0, hits);
    int64_t d1, d2, bad1, bad2, n1, n2;
    double m1, m2;
    if (run_chain("transient_restore_hd", x, sr, blk, &d1, &m1, &bad1, &n1)) return 1;
    if (run_chain("hit_detect;transient_restore_hd", x, sr, blk, &d2, &m2, &bad2, &n2)) return 1;
    printf("standalone TR: delay %lld, max residual %.6g (%lld/%lld above 1e-6)\n",
           (long long)d1, m1, (long long)bad1, (long long)n1);
    printf("hit_detect;TR: delay %lld, max residual %.6g (%lld/%lld above 1e-6)\n",
           (long long)d2, m2, (long long)bad2, (long long)n2);
    if (d1 != 2048) { fprintf(stderr, "FAIL: standalone TR delay %lld != 2048\n", (long long)d1); return 1; }
    if (d2 != 4096) { fprintf(stderr, "FAIL: chain delay %lld != 4096 (sum of reported lookaheads)\n", (long long)d2); return 1; }
    if (m1 > 1e-6) { fprintf(stderr, "FAIL: standalone TR residual %.6g\n", m1); return 1; }
    if (m2 > 1e-6) { fprintf(stderr, "FAIL: two-stage chain residual %.6g (reference misaligned)\n", m2); return 1; }
    printf("PASS: reference aligned (max residual %.6g), total delay 4096\n", m2);
    return 0;
}
