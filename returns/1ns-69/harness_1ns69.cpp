// 1ns-69: how often does hit_detect onset refine depend on the block schedule?
// scan LIB out_summary.csv out_detail.csv sr seed0 seed1 nsched
//   per (sr, seed): gen60 3s/20 hits; ref = uniform 8192; nsched LCG schedules (32..8192)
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
// returns detections; if bounds != null, records block-start positions of the schedule
static std::vector<det_t> run(Lib& L, chain_t* c, const std::vector<float>& sig, Rng& sched,
                              std::vector<int64_t>* bounds) {
    int64_t frames = sig.size(), pos = 0;
    while (pos < frames) {
        if (bounds) bounds->push_back(pos);
        int64_t n = 32 + (int64_t)(sched.uni() * (8192 - 31));
        if (n > frames - pos) n = frames - pos;
        std::vector<float> buf((sig.begin() + pos), (sig.begin() + pos + n));
        if (L.process(c, buf.data(), n) != 0) { fprintf(stderr, "process failed\n"); exit(1); }
        pos += n;
    }
    det_t d[4096];
    int64_t k = L.dets(c, 0, d, 4096);
    return std::vector<det_t>(d, d + k);
}
int main(int argc, char** argv) {
    Lib L; if (!L.load(argv[1])) return 2;
    FILE* fs = fopen(argv[2], "w");
    FILE* fd = fopen(argv[3], "w");
    int sr = atoi(argv[4]), seed0 = atoi(argv[5]), seed1 = atoi(argv[6]), nsched = atoi(argv[7]), ss0 = argc > 8 ? atoi(argv[8]) : 1;
    fprintf(fs, "sr,sig_seed,sched_seed,ndet_ref,ndet,ndiff,maxdt_ms,n_strength_diff,n_klass_diff\n");
    fprintf(fd, "sr,sig_seed,sched_seed,idx,t_ref,t_sched,dt_ms,strength_diff,klass_diff,dist_from_blockstart_samples\n");
    int64_t frames = 3 * sr;
    for (int seed = seed0; seed < seed1; seed++) {
        std::vector<std::vector<float>> sig(1, std::vector<float>(frames, 0.0f));
        gen(sig, sr, seed, 20);
        chain_t* cr = L.create("hit_detect", sr, 1, 8192);
        Rng nosched(1);
        std::vector<det_t> ref;
        {   // uniform 8192 reference
            int64_t pos = 0;
            while (pos < frames) {
                int64_t n = std::min<int64_t>(8192, frames - pos);
                std::vector<float> buf(sig[0].begin() + pos, sig[0].begin() + pos + n);
                L.process(cr, buf.data(), n);
                pos += n;
            }
            det_t d[4096]; int64_t k = L.dets(cr, 0, d, 4096);
            ref.assign(d, d + k);
        }
        L.destroy(cr);
        for (int ss = ss0; ss <= nsched; ss++) {
            chain_t* c = L.create("hit_detect", sr, 1, 8192);
            Rng sched((uint64_t)ss * 2654435761u + 97);
            std::vector<int64_t> bounds;
            std::vector<det_t> cur = run(L, c, sig[0], sched, &bounds);
            L.destroy(c);
            int ndiff = 0, nsd = 0, nkd = 0; double maxdt = 0;
            int64_t ncom = std::min(ref.size(), cur.size());
            for (int64_t i = 0; i < ncom; i++) {
                double dt = cur[i].time_s - ref[i].time_s;
                bool sd = cur[i].strength_db != ref[i].strength_db, kd = cur[i].klass != ref[i].klass;
                if (dt != 0 || sd || kd) {
                    ndiff++; nsd += sd; nkd += kd;
                    if (std::fabs(dt) > maxdt) maxdt = std::fabs(dt);
                    if (dt != 0) {
                        int64_t ton = (int64_t)(cur[i].time_s * sr + 0.5);
                        int64_t dist = -1;
                        auto it = std::upper_bound(bounds.begin(), bounds.end(), ton);
                        if (it != bounds.begin()) dist = ton - *(--it);
                        fprintf(fd, "%d,%d,%d,%lld,%.9f,%.9f,%.4f,%d,%d,%lld\n", sr, seed, ss, (long long)i,
                                ref[i].time_s, cur[i].time_s, dt * 1000, (int)sd, (int)kd, (long long)dist);
                    } else {
                        fprintf(fd, "%d,%d,%d,%lld,%.9f,%.9f,%.4f,%d,%d,-2\n", sr, seed, ss, (long long)i,
                                ref[i].time_s, cur[i].time_s, 0.0, (int)sd, (int)kd);
                    }
                }
            }
            int countdiff = (int)(cur.size() - ref.size());
            fprintf(fs, "%d,%d,%d,%zu,%zu,%d,%.4f,%d,%d\n", sr, seed, ss, ref.size(), cur.size(),
                    ndiff + std::abs(countdiff), maxdt, nsd, nkd);
        }
    }
    fclose(fs); fclose(fd);
    printf("scan done sr=%d seeds %d..%d x %d schedules\n", sr, seed0, seed1 - 1, nsched);
    return 0;
}
