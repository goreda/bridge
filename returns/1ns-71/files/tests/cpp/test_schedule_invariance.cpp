// 1ns-71: hit_detect onset refine is independent of the block schedule.
//   Any block schedule 32..8192 must give a hit_detect detection list
//   bit-identical to uniform 8192 (time_s, strength_db, klass all exact),
//   and audio identical. Before rev10 the envelope history shift dropped
//   samples still inside the refine window, moving onsets by up to ~23 ms
//   for detections within 35 ms after a shift (1ns-69).
#include "hushu/hushu.h"
#include <cmath>
#include <cstdio>
#include <cstring>
#include <vector>

struct Rng {
    uint64_t s;
    explicit Rng(uint64_t seed) : s(seed ? seed : 0x9e3779b97f4a7c15ULL) {}
    uint64_t next() { s ^= s >> 12; s ^= s << 25; s ^= s >> 27; return s * 0x2545F4914F6CDD1DULL; }
    double uni() { return (next() >> 11) * (1.0 / 9007199254740992.0); }
    double gauss() { double u1 = uni(); if (u1 < 1e-12) u1 = 1e-12; return sqrt(-2.0 * log(u1)) * cos(2.0 * M_PI * uni()); }
};
// 1ns-60 generator (same recipe as the grid harnesses)
static void gen(std::vector<std::vector<float>>& ch, int sr, uint64_t seed, int nhits) {
    int64_t n = ch[0].size(); int nc = ch.size();
    Rng r(seed);
    std::vector<double> base(n);
    for (int64_t i = 0; i < n; i++) base[i] = 0.05 * r.gauss();
    double min_pos = 0.35 * sr, max_pos = n - 0.25 * sr;
    for (int k = 0; k < nhits; k++) {
        double span = (max_pos - min_pos) / nhits;
        int64_t p = (int64_t)(min_pos + span * k + 0.1 * span * r.uni() + 0.02 * sr);
        double amp = 0.55 + 0.35 * r.uni(), thump_f = 90.0 + 120.0 * r.uni();
        int len = (int)(0.09 * sr);
        for (int c = 0; c < nc; c++) {
            Rng rh(seed ^ (0x1234 + p * 31 + c));
            for (int j = 0; j < len && p + j < n; j++) {
                double t = (double)j / sr;
                ch[c][p + j] += (float)(amp * (0.7 * rh.gauss() * exp(-t / 0.008) + 0.9 * sin(2 * M_PI * thump_f * t) * exp(-t / 0.03)));
            }
        }
    }
    for (int c = 0; c < nc; c++) {
        Rng rc(seed ^ (0x777 + c * 991));
        for (int64_t i = 0; i < n; i++) {
            double indep = (c == 0) ? 0.0 : 0.02 * rc.gauss();
            double v = base[i] + indep + ch[c][i];
            if (v > 1.0) v = 1.0; if (v < -1.0) v = -1.0;
            ch[c][i] = (float)v;
        }
    }
}
struct Run {
    std::vector<float> out;
    std::vector<hushu_detection_t> hd;
};
// sched > 0: uniform block; sched < 0: LCG random blocks in [32, 8192]
static Run run(const std::vector<std::vector<float>>& sig, int sr, int64_t sched, uint64_t mseed) {
    int nc = sig.size(); int64_t frames = sig[0].size();
    Run r;
    hushu_chain_t* c = hushu_chain_create("hit_detect", sr, nc, 8192);
    if (!c) { fprintf(stderr, "create failed\n"); exit(1); }
    r.out.resize(frames * nc);
    Rng m(mseed);
    int64_t pos = 0;
    while (pos < frames) {
        int64_t n = sched > 0 ? sched : 32 + (int64_t)(m.uni() * (8192 - 31));
        if (n > frames - pos) n = frames - pos;
        std::vector<float> buf(n * nc);
        for (int64_t i = 0; i < n; i++) for (int cc = 0; cc < nc; cc++) buf[i * nc + cc] = sig[cc][pos + i];
        if (hushu_chain_process(c, buf.data(), n) != 0) { fprintf(stderr, "process failed\n"); exit(1); }
        std::memcpy(r.out.data() + pos * nc, buf.data(), sizeof(float) * n * nc);
        pos += n;
    }
    hushu_detection_t d[4096];
    int64_t k = hushu_chain_detections(c, 0, d, 4096);
    r.hd.assign(d, d + k);
    hushu_chain_destroy(c);
    return r;
}
int main() {
    for (int sr : {44100, 48000}) for (int nc : {1, 2}) {
        std::vector<std::vector<float>> sig(nc, std::vector<float>(3 * sr, 0.0f));
        gen(sig, sr, 4242, 20);
        Run ref = run(sig, sr, 8192, 1);
        if (ref.hd.empty()) { fprintf(stderr, "sr %d nc %d: reference found no hits\n", sr, nc); return 1; }
        int nsched = 0;
        for (int64_t sched : {32, 100, 127, 128, 129, 441, 1000, 4096, -7, -99, -12345, -777}) {
            Run r = run(sig, sr, sched, (uint64_t)(sched < 0 ? -sched : 1));
            nsched++;
            if (r.out.size() != ref.out.size() || std::memcmp(r.out.data(), ref.out.data(), r.out.size() * 4)) {
                fprintf(stderr, "sr %d nc %d sched %lld: audio differs\n", sr, nc, (long long)sched); return 1;
            }
            if (r.hd.size() != ref.hd.size() ||
                std::memcmp(r.hd.data(), ref.hd.data(), r.hd.size() * sizeof(hushu_detection_t))) {
                fprintf(stderr, "sr %d nc %d sched %lld: detection list not bit-identical (%zu vs %zu)\n",
                        sr, nc, (long long)sched, r.hd.size(), ref.hd.size()); return 1;
            }
        }
        printf("sr %d nc %d: %d schedules bit-identical to uniform 8192 (%zu detections)\n",
               sr, nc, nsched, ref.hd.size());
    }
    return 0;
}
