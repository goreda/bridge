// 1ns-62(c) differential: rev6 vs rev7 (rate-aware guard). Guard gates create
// only; DSP paths untouched, so 44100/48000 output must stay bit-identical.
// Loads both libhushu.so via dlopen (RTLD_LOCAL), runs the 1ns-60 signal
// (hiss RMS 0.05 + tonbak hits, seed 1000, 3.0 s, mono) live at blocks 441
// and 8192 through "hit_detect;transient_restore_hd" (defaults), writes raw
// interleaved float32 to files; sha256sum compares outside.
#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <string>
#include <vector>
#include <algorithm>

typedef void chain_t;
struct Lib {
    void* dl = nullptr;
    chain_t* (*create)(const char*, int, int, int) = nullptr;
    void (*destroy)(chain_t*) = nullptr;
    void (*process)(chain_t*, float*, int64_t) = nullptr;
    bool load(const char* path) {
        dl = dlopen(path, RTLD_NOW | RTLD_LOCAL);
        if (!dl) { fprintf(stderr, "dlopen %s: %s\n", path, dlerror()); return false; }
        create = (decltype(create))dlsym(dl, "hushu_chain_create");
        destroy = (decltype(destroy))dlsym(dl, "hushu_chain_destroy");
        process = (decltype(process))dlsym(dl, "hushu_chain_process");
        return create && destroy && process;
    }
};
struct Rng {
    uint64_t s;
    explicit Rng(uint64_t seed) : s(seed ? seed : 0x9e3779b97f4a7c15ULL) {}
    uint64_t next() { s ^= s >> 12; s ^= s << 25; s ^= s >> 27; return s * 0x2545F4914F6CDD1DULL; }
    double uni() { return (next() >> 11) * (1.0 / 9007199254740992.0); }
    double gauss() {
        double u1 = uni(); if (u1 < 1e-12) u1 = 1e-12;
        double u2 = uni();
        return sqrt(-2.0 * log(u1)) * cos(2.0 * M_PI * u2);
    }
};
// same generator as 1ns-60 diff_harness.cpp (mono), nhits from seed
static void gen(std::vector<float>& ch, int sr, uint64_t seed, int nhits) {
    int64_t n = ch.size();
    Rng r(seed);
    std::vector<double> base(n);
    for (int64_t i = 0; i < n; i++) base[i] = 0.05 * r.gauss();
    double min_pos = 0.35 * sr, max_pos = n - 0.25 * sr;
    for (int k = 0; k < nhits; k++) {
        double span = (max_pos - min_pos) / nhits;
        int64_t p = (int64_t)(min_pos + span * k + 0.1 * span * r.uni() + 0.02 * sr);
        double amp = 0.55 + 0.35 * r.uni();
        double thump_f = 90.0 + 120.0 * r.uni();
        int len = (int)(0.09 * sr);
        Rng rh(seed ^ (0x1234 + p * 31));
        for (int j = 0; j < len && p + j < n; j++) {
            double t = (double)j / sr;
            double envv = exp(-t / 0.008);
            double snap = rh.gauss() * envv;
            double thump = sin(2.0 * M_PI * thump_f * t) * exp(-t / 0.03);
            double v = base[p + j] + amp * (0.7 * snap + 0.9 * thump);
            if (v > 1.0) v = 1.0; if (v < -1.0) v = -1.0;
            ch[p + j] = (float)v;
        }
    }
    for (int64_t i = 0; i < n; i++) if (ch[i] == 0.0f) ch[i] = (float)base[i];
}
int main(int argc, char** argv) {
    if (argc < 4) { fprintf(stderr, "usage: %s LIB SR BLOCK OUTFILE\n", argv[0]); return 2; }
    const char* libpath = argv[1];
    int sr = atoi(argv[2]), blk = atoi(argv[3]);
    const char* outpath = argv[4];
    Lib L; if (!L.load(libpath)) return 2;
    std::vector<float> sig((int64_t)(3.0 * sr), 0.0f);
    gen(sig, sr, 1000, 7);
    chain_t* c = L.create("hit_detect;transient_restore_hd", sr, 1, blk);
    if (!c) { fprintf(stderr, "create failed @%d\n", sr); return 1; }
    std::vector<float> out(sig.size());
    int64_t p = 0;
    while (p < (int64_t)sig.size()) {
        int64_t n = std::min<int64_t>(blk, sig.size() - p);
        std::vector<float> b(n);
        std::memcpy(b.data(), sig.data() + p, sizeof(float) * n);
        L.process(c, b.data(), n);
        std::memcpy(out.data() + p, b.data(), sizeof(float) * n);
        p += n;
    }
    L.destroy(c);
    FILE* f = fopen(outpath, "wb");
    fwrite(out.data(), sizeof(float), out.size(), f);
    fclose(f);
    printf("wrote %s (%lld frames)\n", outpath, (long long)out.size());
    return 0;
}
