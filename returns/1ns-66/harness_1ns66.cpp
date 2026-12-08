// 1ns-66: does hit_detect output depend on block size? (read-only probe, rev7)
#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <string>
#include <vector>
#include "/tmp/rt62/signal_58_sr.hpp"
typedef struct { double time_s; double strength_db; int klass; } det_t;
typedef void chain_t;
struct Lib {
    void* dl = nullptr;
    chain_t* (*create)(const char*, int, int, int) = nullptr;
    void (*destroy)(chain_t*) = nullptr;
    int (*process)(chain_t*, float*, int64_t) = nullptr;
    int64_t (*dets)(chain_t*, int, det_t*, int64_t) = nullptr;
    bool load(const char* path) {
        dl = dlopen(path, RTLD_NOW | RTLD_LOCAL);
        if (!dl) { fprintf(stderr, "dlopen %s: %s\n", path, dlerror()); return false; }
        create = (decltype(create))dlsym(dl, "hushu_chain_create");
        destroy = (decltype(destroy))dlsym(dl, "hushu_chain_destroy");
        process = (decltype(process))dlsym(dl, "hushu_chain_process");
        dets = (decltype(dets))dlsym(dl, "hushu_chain_detections");
        return create && destroy && process && dets;
    }
};
struct Rng {
    uint64_t s;
    explicit Rng(uint64_t seed) : s(seed ? seed : 0x9e3779b97f4a7c15ULL) {}
    uint64_t next() { s ^= s >> 12; s ^= s << 25; s ^= s >> 27; return s * 0x2545F4914F6CDD1DULL; }
    double uni() { return (next() >> 11) * (1.0 / 9007199254740992.0); }
    double gauss() { double u1 = uni(); if (u1 < 1e-12) u1 = 1e-12; return sqrt(-2.0 * log(u1)) * cos(2.0 * M_PI * uni()); }
};
// 1ns-60 generator, identical to harness_1ns65/harness_1ns63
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
static const int BLKS[9] = {32, 100, 127, 128, 129, 441, 1000, 4096, 8192};
static int run_one(Lib& L, const std::vector<std::vector<float>>& ch, int sr, int blk, FILE* f,
                   const char* kind, long id) {
    int nc = ch.size(); int64_t N = ch[0].size();
    chain_t* c = L.create("hit_detect", sr, nc, blk);
    if (!c) { fprintf(stderr, "create failed blk=%d\n", blk); return -1; }
    std::vector<float> buf((int64_t)blk * nc);
    int64_t pos = 0;
    while (pos < N) {
        int64_t n = std::min<int64_t>(blk, N - pos);
        for (int64_t i = 0; i < n; i++)
            for (int cc = 0; cc < nc; cc++) buf[i * nc + cc] = ch[cc][pos + i];
        int rc = L.process(c, buf.data(), n);
        if (rc != 0) { fprintf(stderr, "process rc=%d blk=%d\n", rc, blk); L.destroy(c); return -1; }
        pos += n;
    }
    det_t out[4096];
    int64_t nd = L.dets(c, 0, out, 4096);
    for (int64_t i = 0; i < nd; i++)
        fprintf(f, "%s,%ld,%d,%d,%d,%.9f,%.6f,%d\n", kind, id, sr, nc, blk, out[i].time_s, out[i].strength_db, out[i].klass);
    L.destroy(c);
    return (int)nd;
}
int main(int argc, char** argv) {
    // grid LIB CSV seed0 seed1   -> 1ns-60 signals, 3s, nhits=20
    // ghost LIB CSV              -> 1ns-64 ghost signal (cls 0), 8s mono
    Lib L; if (!L.load(argv[2])) return 2;
    FILE* f = fopen(argv[3], "w");
    fprintf(f, "kind,id,sr,ch,blk,time_s,strength_db,klass\n");
    std::string mode = argv[1];
    if (mode == "grid") {
        int s0 = atoi(argv[4]), s1 = atoi(argv[5]);
        for (int sr : {44100, 48000}) for (int nc : {1, 2}) for (int seed = s0; seed < s1; seed++) {
            std::vector<std::vector<float>> ch(nc, std::vector<float>(3 * sr, 0.0f));
            gen(ch, sr, seed, 20);
            for (int b = 0; b < 9; b++) {
                int nd = run_one(L, ch, sr, BLKS[b], f, "gen60", seed);
                printf("gen60 seed=%d sr=%d ch=%d blk=%d nd=%d\n", seed, sr, nc, BLKS[b], nd);
            }
        }
    } else if (mode == "ghost") {
        for (int sr : {44100, 48000}) {
            std::vector<float> hiss, ref; std::vector<int64_t> T;
            build_signal_58_sr(0, sr, hiss, ref, T);
            std::vector<std::vector<float>> ch(1, ref);
            for (int b = 0; b < 9; b++) {
                int nd = run_one(L, ch, sr, BLKS[b], f, "ghost", 0);
                printf("ghost sr=%d ch=1 blk=%d nd=%d\n", sr, BLKS[b], nd);
            }
        }
    }
    fclose(f);
    return 0;
}
