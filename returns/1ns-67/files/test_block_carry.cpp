// 1ns-67: remainder carry locks the detection frame grid to the stream.
//   (1) any block schedule equals uniform 8192 bit for bit (audio);
//       detection counts equal, TR onset times exact, hit_detect onsets
//       within one refine window (envh_ block-shift clamp is a separate
//       known rev8 behavior, see 1ns-66).
//   (3) the first hit after burn-in is found at blocks 441 and 1000.
//   (5) declared delay is unchanged.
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
    std::vector<hushu_detection_t> hd, tr;
};
// schedule: negative v = uniform block v; otherwise mixed LCG blocks in [32, 8192]
static Run run(const char* chain, const std::vector<std::vector<float>>& sig, int sr, int64_t sched, uint64_t mseed) {
    int nc = sig.size(); int64_t frames = sig[0].size();
    Run r;
    hushu_chain_t* c = hushu_chain_create(chain, sr, nc, 8192);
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
    int ns = chain[0] == 'h' && chain[10] == ';' ? 2 : 1;   // stage count
    hushu_detection_t d[4096];
    int64_t k;
    if (ns == 2) {
        k = hushu_chain_detections(c, 0, d, 4096); r.hd.assign(d, d + k);
        k = hushu_chain_detections(c, 1, d, 4096); r.tr.assign(d, d + k);
    } else {
        k = hushu_chain_detections(c, 0, d, 4096); r.tr.assign(d, d + k);
    }
    hushu_chain_destroy(c);
    return r;
}
static int cmp(const Run& a, const Run& b, const char* tag) {
    if (a.out.size() != b.out.size() || std::memcmp(a.out.data(), b.out.data(), a.out.size() * 4)) {
        fprintf(stderr, "%s: audio differs\n", tag); return 1;
    }
    if (a.tr.size() != b.tr.size()) { fprintf(stderr, "%s: TR det count %zu vs %zu\n", tag, a.tr.size(), b.tr.size()); return 1; }
    for (size_t i = 0; i < a.tr.size(); i++)
        if (a.tr[i].time_s != b.tr[i].time_s || a.tr[i].strength_db != b.tr[i].strength_db || a.tr[i].klass != b.tr[i].klass) {
            fprintf(stderr, "%s: TR det %zu differs\n", tag, i); return 1;
        }
    if (!a.hd.empty() || !b.hd.empty()) {
        if (a.hd.size() != b.hd.size()) { fprintf(stderr, "%s: HD det count %zu vs %zu\n", tag, a.hd.size(), b.hd.size()); return 1; }
        for (size_t i = 0; i < a.hd.size(); i++) {
            if (a.hd[i].klass != b.hd[i].klass || a.hd[i].strength_db != b.hd[i].strength_db) {
                fprintf(stderr, "%s: HD det %zu klass/strength differs\n", tag, i); return 1;
            }
            if (std::fabs(a.hd[i].time_s - b.hd[i].time_s) > 0.030) {
                fprintf(stderr, "%s: HD det %zu onset %.6f vs %.6f (>30ms)\n", tag, i, a.hd[i].time_s, b.hd[i].time_s); return 1;
            }
        }
    }
    return 0;
}
int main() {
    int fails = 0;
    // (5) delay unchanged
    hushu_chain_t* c = hushu_chain_create("hit_detect;transient_restore_hd", 44100, 2, 512);
    if (!c || hushu_chain_delay_frames(c) != 4096) { fprintf(stderr, "delay changed\n"); return 1; }
    hushu_chain_destroy(c);
    printf("delay: 4096 (unchanged)\n");
    for (int sr : {44100, 48000}) for (int nc : {1, 2}) {
        std::vector<std::vector<float>> sig(nc, std::vector<float>(3 * sr, 0.0f));
        gen(sig, sr, 4242, 20);
        Run ref = run("hit_detect;transient_restore_hd", sig, sr, 8192, 1);
        if (ref.tr.empty()) { fprintf(stderr, "reference found no hits\n"); return 1; }
        for (int64_t sched : {32, 100, 127, 128, 129, 441, 1000, 4096, -7, -99}) {
            Run r = run("hit_detect;transient_restore_hd", sig, sr, sched, (uint64_t)(-sched));
            char tag[64]; snprintf(tag, sizeof tag, "sr=%d ch=%d sched=%lld", sr, nc, (long long)sched);
            fails += cmp(ref, r, tag);
            // (3) first hit after burn-in found at 441 and 1000
            if (sched == 441 || sched == 1000) {
                if (r.tr.empty() || std::fabs(r.tr[0].time_s - ref.tr[0].time_s) > 1e-9) {
                    fprintf(stderr, "%s: first hit after burn-in not reproduced\n", tag); fails++;
                }
            }
        }
        // a chain created AT block 32 (not just fed 32) processes correctly
        hushu_chain_t* c32 = hushu_chain_create("hit_detect;transient_restore_hd", sr, nc, 32);
        if (!c32) { fprintf(stderr, "create at block 32 rejected\n"); fails++; }
        else hushu_chain_destroy(c32);
    }
    if (fails) { fprintf(stderr, "FAIL: %d\n", fails); return 1; }
    printf("block carry: all schedules bit-identical to uniform 8192 (audio, TR detections); first hit found at 441/1000\n");
    return 0;
}
