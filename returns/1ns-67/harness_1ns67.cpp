// 1ns-67: (1) schedule invariance vs uniform 8192 (gen60 20 seeds + ghost);
// (c) rev8-vs-rev9 sha256 pairs on the non-multiple-of-128 grid cells.
#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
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
static std::string sha256_of(const std::vector<float>& v) {
    FILE* f = fopen("/tmp/rt67/_h.bin", "wb");
    fwrite(v.data(), 4, v.size(), f); fclose(f);
    system("sha256sum /tmp/rt67/_h.bin | cut -d' ' -f1 > /tmp/rt67/_h.txt");
    char buf[80] = {0};
    f = fopen("/tmp/rt67/_h.txt", "r"); if (f) { fscanf(f, "%79s", buf); fclose(f); }
    return buf;
}
// sched > 0: uniform block; sched < 0: mixed LCG blocks in [32,8192]
static void run(Lib& L, const char* chain, const std::vector<std::vector<float>>& sig, int sr,
                int64_t sched, uint64_t mseed, std::vector<float>& out, std::vector<det_t>& dtr) {
    int nc = sig.size(); int64_t frames = sig[0].size();
    chain_t* c = L.create(chain, sr, nc, 8192);
    if (!c) { fprintf(stderr, "create failed\n"); exit(1); }
    out.assign(frames * nc, 0.0f);
    Rng m(mseed);
    int64_t pos = 0;
    while (pos < frames) {
        int64_t n = sched > 0 ? sched : 32 + (int64_t)(m.uni() * (8192 - 31));
        if (n > frames - pos) n = frames - pos;
        std::vector<float> buf(n * nc);
        for (int64_t i = 0; i < n; i++) for (int cc = 0; cc < nc; cc++) buf[i * nc + cc] = sig[cc][pos + i];
        if (L.process(c, buf.data(), n) != 0) { fprintf(stderr, "process failed\n"); exit(1); }
        std::memcpy(out.data() + pos * nc, buf.data(), 4 * n * nc);
        pos += n;
    }
    det_t d[4096];
    int stage = strchr(chain, ';') ? 1 : 0;
    int64_t k = L.dets(c, stage, d, 4096);
    dtr.assign(d, d + k);
    L.destroy(c);
}
int main(int argc, char** argv) {
    std::string mode = argv[1];
    if (mode == "sched") {
        // sched LIB CSV : rev9 schedule invariance, audio + TR detections vs uniform 8192
        Lib L; if (!L.load(argv[2])) return 2;
        FILE* csv = fopen(argv[3], "w");
        fprintf(csv, "kind,id,sr,ch,sched,audio_identical,first_diff,ndet_ref,ndet,det_times_exact\n");
        int seed0 = atoi(argv[4]), seed1 = atoi(argv[5]);
        const int64_t scheds[11] = {32, 100, 127, 128, 129, 441, 1000, 4096, -7, -99, -12345};
        int cells = 0, ok = 0;
        for (int sr : {44100, 48000}) for (int nc : {1, 2}) for (int seed = seed0; seed < seed1; seed++) {
            std::vector<std::vector<float>> sig(nc, std::vector<float>(3 * sr, 0.0f));
            gen(sig, sr, seed, 20);
            std::vector<float> ref; std::vector<det_t> rd;
            run(L, "hit_detect;transient_restore_hd", sig, sr, 8192, 1, ref, rd);
            for (int64_t sc : scheds) {
                std::vector<float> out; std::vector<det_t> dd;
                run(L, "hit_detect;transient_restore_hd", sig, sr, sc, (uint64_t)(-sc), out, dd);
                int bit = 1; int64_t fd = -1;
                for (size_t i = 0; i < out.size(); i++)
                    if (std::memcmp(&out[i], &ref[i], 4)) { bit = 0; fd = i; break; }
                int detok = (dd.size() == rd.size());
                if (detok) for (size_t i = 0; i < dd.size(); i++)
                    if (dd[i].time_s != rd[i].time_s || dd[i].strength_db != rd[i].strength_db || dd[i].klass != rd[i].klass) { detok = 0; break; }
                fprintf(csv, "gen60,%d,%d,%d,%lld,%d,%lld,%zu,%zu,%d\n", seed, sr, nc, (long long)sc, bit, (long long)fd, rd.size(), dd.size(), detok);
                cells++; ok += (bit && detok);
            }
        }
        for (int sr : {44100, 48000}) if (seed0 < 0) {   // 1ns-64 ghost signal (cls 0, mono); only when seed0 < 0
            std::vector<float> hiss, refsig; std::vector<int64_t> T;
            build_signal_58_sr(0, sr, hiss, refsig, T);
            std::vector<std::vector<float>> sig(1, refsig);
            std::vector<float> ref; std::vector<det_t> rd;
            run(L, "hit_detect;transient_restore_hd", sig, sr, 8192, 1, ref, rd);
            for (int64_t sc : scheds) {
                std::vector<float> out; std::vector<det_t> dd;
                run(L, "hit_detect;transient_restore_hd", sig, sr, sc, (uint64_t)(-sc), out, dd);
                int bit = 1; int64_t fd = -1;
                for (size_t i = 0; i < out.size(); i++)
                    if (std::memcmp(&out[i], &ref[i], 4)) { bit = 0; fd = i; break; }
                int detok = (dd.size() == rd.size());
                if (detok) for (size_t i = 0; i < dd.size(); i++)
                    if (dd[i].time_s != rd[i].time_s || dd[i].strength_db != rd[i].strength_db || dd[i].klass != rd[i].klass) { detok = 0; break; }
                fprintf(csv, "ghost,0,%d,1,%lld,%d,%lld,%zu,%zu,%d\n", sr, (long long)sc, bit, (long long)fd, rd.size(), dd.size(), detok);
                cells++; ok += (bit && detok);
            }
        }
        fclose(csv);
        printf("sched done: %d/%d cells identical to uniform 8192 (audio + TR detections)\n", ok, cells);
    } else if (mode == "hashgrid") {
        // hashgrid LIBA LIBB CSV seed0 seed1 : (c) rev8 vs rev9 on non-multiple blocks
        Lib A, B; if (!A.load(argv[2]) || !B.load(argv[3])) return 2;
        FILE* csv = fopen(argv[4], "w");
        FILE* dcsv = fopen(argv[7], "w");
        fprintf(csv, "chain,sr,ch,seed,blk,differ,first_diff,ndetA,ndetB,det_equal\n");
        fprintf(dcsv, "lib,chain,sr,ch,seed,blk,stage,idx,time_s,strength_db,klass\n");
        int seed0 = atoi(argv[5]), seed1 = atoi(argv[6]);
        const char* chains[3] = {"hit_detect", "transient_restore_hd", "hit_detect;transient_restore_hd"};
        const int blks[3] = {128, 4096, 8192};   // (2): multiples of hop only
        int cells = 0, ndiff = 0;
        for (int seed = seed0; seed < seed1; seed++)
        for (int ci = 0; ci < 3; ci++)
        for (int sr : {44100, 48000})
        for (int nc : {1, 2})
        for (int bi = 0; bi < 3; bi++) {
            int nhits = 5 + (seed * 2654435761u % 5);
            std::vector<std::vector<float>> sig(nc, std::vector<float>(3 * sr, 0.0f));
            gen(sig, sr, (uint64_t)seed, nhits);
            std::vector<float> oa, ob; std::vector<det_t> da, db;
            std::vector<det_t> ha2, hb2;   // stage-0 (hit_detect) dets for the 2-stage chain
            run(A, chains[ci], sig, sr, blks[bi], 1, oa, da);
            run(B, chains[ci], sig, sr, blks[bi], 1, ob, db);
            int diff = 0; int64_t fd = -1;
            for (size_t i = 0; i < oa.size(); i++)
                if (std::memcmp(&oa[i], &ob[i], 4)) { diff = 1; fd = i; break; }
            int deteq = (da.size() == db.size());
            if (deteq) for (size_t i = 0; i < da.size(); i++)
                if (da[i].time_s != db[i].time_s || da[i].strength_db != db[i].strength_db || da[i].klass != db[i].klass) { deteq = 0; break; }
            fprintf(csv, "%s,%d,%d,%d,%d,%d,%lld,%zu,%zu,%d\n", chains[ci], sr, nc, seed, blks[bi], diff, (long long)fd, da.size(), db.size(), deteq);
            int stage = strchr(chains[ci], ';') ? 1 : 0;
            for (size_t i = 0; i < da.size(); i++)
                fprintf(dcsv, "rev8,%s,%d,%d,%d,%d,%d,%zu,%.9f,%.6f,%d\n", chains[ci], sr, nc, seed, blks[bi], stage, i, da[i].time_s, da[i].strength_db, da[i].klass);
            for (size_t i = 0; i < db.size(); i++)
                fprintf(dcsv, "rev9,%s,%d,%d,%d,%d,%d,%zu,%.9f,%.6f,%d\n", chains[ci], sr, nc, seed, blks[bi], stage, i, db[i].time_s, db[i].strength_db, db[i].klass);
            cells++; ndiff += diff;
        }
        fclose(csv); fclose(dcsv);
        printf("hashgrid chunk done: %d/%d cells differ (audio)\n", ndiff, cells);
    }
    return 0;
}
