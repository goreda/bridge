// 1ns-71: rev9-vs-rev10 on the 1ns-60 grid (all chains, 1680 cells):
// audio bit-identity per cell; per-stage detection compare (count,
// strength_db and klass exact; onset dt stats for hit_detect).
// grid ALIB BLIB CSV seed0 seed1   Linux g++ -std=c++17 -O2 -ldl
#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <vector>
#include <algorithm>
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
// 1ns-60 generator, identical to harness_1ns65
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
int main(int argc, char** argv) {
    Lib A, B;
    if (!A.load(argv[1]) || !B.load(argv[2])) return 2;
    FILE* csv = fopen(argv[3], "w");
    int seed0 = atoi(argv[4]), seed1 = atoi(argv[5]);
    fprintf(csv, "seed,chain,sr,ch,block,bit_identical,first_diff,ndet_a,ndet_b,n_onset_diff,max_dt_ms,n_strength_diff,n_klass_diff\n");
    const char* chains[3] = {"hit_detect", "transient_restore_hd", "hit_detect;transient_restore_hd"};
    const int srs[2] = {44100, 48000}, ncs[2] = {1, 2}, blks[7] = {32, 100, 128, 441, 1000, 4096, 8192};
    int ncell = 0, nident = 0, ncell_skeq = 0;
    long nonset = 0; double maxdt_all = 0;
    for (int seed = seed0; seed < seed1; seed++)
    for (int ci = 0; ci < 3; ci++)
    for (int si = 0; si < 2; si++)
    for (int chi = 0; chi < 2; chi++)
    for (int bi = 0; bi < 7; bi++) {
        int sr = srs[si], nc = ncs[chi], blk = blks[bi];
        int nhits = 5 + (seed * 2654435761u % 5);
        int64_t frames = (int64_t)(3.0 * sr);
        std::vector<std::vector<float>> sig(nc, std::vector<float>(frames, 0.0f));
        gen(sig, sr, (uint64_t)seed, nhits);
        std::vector<float> in(frames * nc);
        for (int64_t i = 0; i < frames; i++) for (int c = 0; c < nc; c++) in[i * nc + c] = sig[c][i];
        std::vector<float> oa(frames * nc), ob(frames * nc);
        chain_t* ca = A.create(chains[ci], sr, nc, blk);
        chain_t* cb = B.create(chains[ci], sr, nc, blk);
        int bit = 1; int64_t fd = -2;
        if (ca && cb) {
            fd = -1;
            for (int64_t p = 0; p < frames; p += blk) {
                int64_t n = std::min<int64_t>(blk, frames - p);
                std::vector<float> ba(in.begin() + p * nc, in.begin() + (p + n) * nc), bb = ba;
                A.process(ca, ba.data(), n); B.process(cb, bb.data(), n);
                std::memcpy(oa.data() + p * nc, ba.data(), sizeof(float) * n * nc);
                std::memcpy(ob.data() + p * nc, bb.data(), sizeof(float) * n * nc);
            }
            for (int64_t i = 0; i < frames * nc; i++)
                if (std::memcmp(&oa[i], &ob[i], 4) != 0) { bit = 0; fd = i; break; }
        } else bit = (ca == cb);
        // detections: stage 0 (hit_detect when present); combined cell stats
        long nda = 0, ndb = 0, nod = 0, nsd = 0, nkd = 0; double mdt = 0;
        int nstages = (ci == 2) ? 2 : 1;
        if (ca && cb) for (int st = 0; st < nstages; st++) {
            det_t da[4096], db[4096];
            int64_t ka = A.dets(ca, st, da, 4096), kb = B.dets(cb, st, db, 4096);
            nda += ka; ndb += kb;
            int64_t kcom = std::min(ka, kb);
            for (int64_t i = 0; i < kcom; i++) {
                double dt = da[i].time_s - db[i].time_s;
                bool sd = da[i].strength_db != db[i].strength_db, kd = da[i].klass != db[i].klass;
                if (dt != 0) { nod++; if (std::fabs(dt) > mdt) mdt = std::fabs(dt); }
                nsd += sd; nkd += kd;
            }
            nod += llabs(ka - kb);  // count mismatch counts as onset-list change
        }
        fprintf(csv, "%d,%s,%d,%d,%d,%d,%lld,%ld,%ld,%ld,%.4f,%ld,%ld\n",
                seed, chains[ci], sr, nc, blk, bit, (long long)fd, nda, ndb, nod, mdt * 1000, nsd, nkd);
        ncell++; nident += bit;
        if (nsd == 0 && nkd == 0) ncell_skeq++;
        nonset += nod; if (mdt * 1000 > maxdt_all) maxdt_all = mdt * 1000;
        if (ca) A.destroy(ca); if (cb) B.destroy(cb);
    }
    fclose(csv);
    printf("grid %d..%d: %d cells, %d bit-identical audio, %d cells strength/klass equal, %ld onset changes, max %.4f ms\n",
           seed0, seed1 - 1, ncell, nident, ncell_skeq, nonset, maxdt_all);
    return 0;
}
