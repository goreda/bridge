// 1ns-63: offline/live differential, NaN/Inf edges, >4096 detections. Read-only
// pass: no src change in either rev. Both libhushu.so via dlopen (RTLD_LOCAL).
// Modes: grid | naninf | cap4096. Linux g++ -std=c++17 -O2.
#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <string>
#include <vector>
#include <algorithm>

typedef struct { double time_s; double strength_db; int klass; } det_t;
typedef void chain_t;

struct Lib {
    void* dl = nullptr;
    chain_t* (*create)(const char*, int, int, int) = nullptr;
    void (*destroy)(chain_t*) = nullptr;
    void (*process)(chain_t*, float*, int64_t) = nullptr; // rev2: void, rev5+: int (ignored)
    int (*process_offline)(chain_t*, const float*, float*, int64_t) = nullptr;
    int64_t (*detections)(chain_t*, int, det_t*, int64_t) = nullptr;
    bool load(const char* path) {
        dl = dlopen(path, RTLD_NOW | RTLD_LOCAL);
        if (!dl) { fprintf(stderr, "dlopen %s: %s\n", path, dlerror()); return false; }
        create = (decltype(create))dlsym(dl, "hushu_chain_create");
        destroy = (decltype(destroy))dlsym(dl, "hushu_chain_destroy");
        process = (decltype(process))dlsym(dl, "hushu_chain_process");
        process_offline = (decltype(process_offline))dlsym(dl, "hushu_chain_process_offline");
        detections = (decltype(detections))dlsym(dl, "hushu_chain_detections");
        return create && destroy && process && process_offline && detections;
    }
};
// xorshift64* + Box-Muller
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

// synthetic tape hiss + `nhits` tonbak-like hits (broadband snap + low thump)
static void gen_hiss_hits(std::vector<std::vector<float>>& ch, int sr, uint64_t seed, int nhits) {
    int64_t n = ch[0].size();
    int nc = ch.size();
    Rng r(seed);
    std::vector<double> base(n);
    for (int64_t i = 0; i < n; i++) base[i] = 0.05 * r.gauss();
    // hit positions: at least 0.35 s in, at least 0.22 s apart, 0.25 s from end
    double min_pos = 0.35 * sr, max_pos = n - 0.25 * sr;
    std::vector<int64_t> pos;
    for (int k = 0; k < nhits; k++) {
        double span = (max_pos - min_pos) / nhits;
        int64_t p = (int64_t)(min_pos + span * k + 0.1 * span * r.uni() + 0.02 * sr);
        pos.push_back(p);
    }
    std::vector<std::vector<double>> hits(nc, std::vector<double>(n, 0.0));
    for (int64_t p : pos) {
        double amp = 0.55 + 0.35 * r.uni();
        double thump_f = 90.0 + 120.0 * r.uni();
        int len = (int)(0.09 * sr);
        for (int c = 0; c < nc; c++) {
            Rng rh(seed ^ (0x1234 + p * 31 + c));   // per-channel noise, same envelope
            for (int j = 0; j < len && p + j < n; j++) {
                double t = (double)j / sr;
                double envv = exp(-t / 0.008);
                double snap = rh.gauss() * envv;
                double thump = sin(2.0 * M_PI * thump_f * t) * exp(-t / 0.03);
                hits[c][p + j] += amp * (0.7 * snap + 0.9 * thump);
            }
        }
    }
    for (int c = 0; c < nc; c++) {
        Rng rc(seed ^ (0x777 + c * 991));
        for (int64_t i = 0; i < n; i++) {
            double indep = (c == 0) ? 0.0 : 0.02 * rc.gauss();
            double v = base[i] + indep + hits[c][i];
            if (v > 1.0) v = 1.0; if (v < -1.0) v = -1.0;
            ch[c][i] = (float)v;
        }
    }
}


// ---- shared runners ----
static std::vector<float> run_live(Lib& L, const char* chain, int sr, int nc, int blk,
                                   const std::vector<std::vector<float>>& sig) {
    int64_t frames = sig[0].size();
    std::vector<float> in(frames * nc), out(frames * nc, 0.0f);
    for (int64_t i = 0; i < frames; i++)
        for (int c = 0; c < nc; c++) in[i * nc + c] = sig[c][i];
    chain_t* h = L.create(chain, sr, nc, blk);
    if (!h) return std::vector<float>();
    int64_t p = 0;
    while (p < frames) {
        int64_t n = std::min<int64_t>(blk, frames - p);
        std::vector<float> b(n * nc);
        std::memcpy(b.data(), in.data() + p * nc, sizeof(float) * n * nc);
        L.process(h, b.data(), n);
        std::memcpy(out.data() + p * nc, b.data(), sizeof(float) * n * nc);
        p += n;
    }
    L.destroy(h);
    return out;
}
static std::vector<float> run_offline(Lib& L, const char* chain, int sr, int nc,
                                      const std::vector<std::vector<float>>& sig, int* rc_out) {
    int64_t frames = sig[0].size();
    std::vector<float> in(frames * nc), out(frames * nc, 0.0f);
    for (int64_t i = 0; i < frames; i++)
        for (int c = 0; c < nc; c++) in[i * nc + c] = sig[c][i];
    chain_t* h = L.create(chain, sr, nc, 8192);
    if (!h) { *rc_out = -100; return std::vector<float>(); }
    *rc_out = L.process_offline(h, in.data(), out.data(), frames);
    L.destroy(h);
    return out;
}
static void cmp(const std::vector<float>& a, const std::vector<float>& b,
                int& bit, int64_t& first, double& maxd) {
    bit = 1; first = -1; maxd = 0.0;
    if (a.size() != b.size()) { bit = 0; first = 0; maxd = 1e30; return; }
    for (size_t i = 0; i < a.size(); i++) {
        if (std::memcmp(&a[i], &b[i], 4) != 0) {
            bit = 0; if (first < 0) first = (int64_t)i;
            double d = std::fabs((double)a[i] - (double)b[i]);
            if (!(d <= maxd)) maxd = d; // NaN-aware: keep max of non-NaN
        }
    }
}

int main(int argc, char** argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s MODE REV2LIB REV6LIB [args]\n", argv[0]); return 2; }
    std::string mode = argv[1];
    Lib l2, l6;
    if (!l2.load(argv[2]) || !l6.load(argv[3])) return 2;
    const char* chains[3] = {"hit_detect", "transient_restore_hd", "hit_detect;transient_restore_hd"};
    const int srs[2] = {44100, 48000};
    const int ncs[2] = {1, 2};

    if (mode == "grid") {
        // (a) 1ns-60 grid: 20 seeds x 3 chains x 2 sr x 2 ch; rev6 offline vs
        // rev6 live@441 and live@8192; rev2 offline vs rev6 offline.
        int seed0 = argc > 5 ? atoi(argv[5]) : 1000, seed1 = argc > 6 ? atoi(argv[6]) : 1020;
        FILE* csv = fopen(argv[4], "w");
        fprintf(csv, "seed,chain,sr,ch,pair,frames,create_ok,bit_identical,first_diff,max_abs\n");
        int nident[3] = {0, 0, 0}, ntot = 0;
        for (int seed = seed0; seed < seed1; seed++)
        for (int ci = 0; ci < 3; ci++)
        for (int si = 0; si < 2; si++)
        for (int chi = 0; chi < 2; chi++) {
            int sr = srs[si], nc = ncs[chi];
            int nhits = 5 + (seed * 2654435761u % 5);
            int64_t frames = (int64_t)(3.0 * sr);
            std::vector<std::vector<float>> sig(nc, std::vector<float>(frames));
            gen_hiss_hits(sig, sr, (uint64_t)seed, nhits);
            std::vector<float> o6l441 = run_live(l6, chains[ci], sr, nc, 441, sig);
            std::vector<float> o6l8192 = run_live(l6, chains[ci], sr, nc, 8192, sig);
            int rc6 = 0, rc2 = 0;
            std::vector<float> o6off = run_offline(l6, chains[ci], sr, nc, sig, &rc6);
            std::vector<float> o2off = run_offline(l2, chains[ci], sr, nc, sig, &rc2);
            const char* pairs[3] = {"rev6off_vs_rev6live441", "rev6off_vs_rev6live8192", "rev2off_vs_rev6off"};
            std::vector<float>* A[3] = {&o6off, &o6off, &o2off};
            std::vector<float>* B[3] = {&o6l441, &o6l8192, &o6off};
            for (int pi = 0; pi < 3; pi++) {
                int bit; int64_t fd; double md;
                if (A[pi]->empty() || B[pi]->empty()) { bit = 0; fd = -2; md = -1; }
                else cmp(*A[pi], *B[pi], bit, fd, md);
                fprintf(csv, "%d,%s,%d,%d,%s,%lld,%d,%d,%lld,%.9g\n", seed, chains[ci], sr, nc,
                        pairs[pi], (long long)frames, (rc6 == 0 && rc2 == 0), bit, (long long)fd, md);
                if (pi == 0) ntot++;
                if (bit) nident[pi]++;
            }
        }
        fclose(csv);
        printf("grid done: %d cells; bit-identical: off_vs_live441 %d/%d, off_vs_live8192 %d/%d, rev2off_vs_rev6off %d/%d\n",
               ntot, nident[0], ntot, nident[1], ntot, nident[2], ntot);
    } else if (mode == "naninf") {
        // (b) one NaN / one Inf sample at index 100000 in a 3 s mono 44.1k
        // hiss+hits signal, seed 1000. live@441 and offline, rev2 and rev6,
        // chains hit_detect and hit_detect;transient_restore_hd.
        FILE* csv = fopen(argv[4], "w");
        fprintf(csv, "rev,chain,mode,kind,proc_rc,frames,first_nonfinite,last_nonfinite,n_nonfinite,out_at_end_finite,n_dets,dets_nonfinite\n");
        const char* kinds[2] = {"nan", "inf"};
        const char* nchains[2] = {"hit_detect", "hit_detect;transient_restore_hd"};
        Lib* libs[2] = {&l2, &l6};
        const char* revn[2] = {"rev2", "rev6"};
        for (int li = 0; li < 2; li++)
        for (int ci = 0; ci < 2; ci++)
        for (int ki = 0; ki < 2; ki++)
        for (int mo = 0; mo < 2; mo++) {
            int sr = 44100, nc = 1;
            int64_t frames = (int64_t)(3.0 * sr);
            std::vector<std::vector<float>> sig(nc, std::vector<float>(frames));
            gen_hiss_hits(sig, sr, 1000, 7);
            sig[0][100000] = (ki == 0) ? (float)(0.0 / 0.0) : (float)(1.0 / 0.0);
            std::vector<float> out; int rc = 0;
            chain_t* h = libs[li]->create(nchains[ci], sr, nc, mo == 0 ? 441 : 8192);
            if (!h) { fprintf(csv, "%s,%s,%s,%s,-100,%lld,,,,,,,\n", revn[li], nchains[ci], mo ? "offline" : "live441", kinds[ki], (long long)frames); continue; }
            out.assign(frames, 0.0f);
            if (mo == 0) {
                int64_t p = 0;
                while (p < frames) {
                    int64_t n = std::min<int64_t>(441, frames - p);
                    std::vector<float> b(n);
                    for (int64_t i = 0; i < n; i++) b[i] = sig[0][p + i];
                    libs[li]->process(h, b.data(), n);
                    for (int64_t i = 0; i < n; i++) out[p + i] = b[i];
                    p += n;
                }
            } else {
                std::vector<float> in(frames);
                for (int64_t i = 0; i < frames; i++) in[i] = sig[0][i];
                rc = libs[li]->process_offline(h, in.data(), out.data(), frames);
            }
            int64_t first = -1, last = -1, cnt = 0;
            for (int64_t i = 0; i < frames; i++) if (!std::isfinite(out[i])) { if (first < 0) first = i; last = i; cnt++; }
            std::vector<det_t> d(8192);
            int64_t nd = libs[li]->detections(h, 0, d.data(), 8192);
            int dnf = 0;
            for (int64_t i = 0; i < nd; i++) if (!std::isfinite(d[i].time_s) || !std::isfinite(d[i].strength_db)) dnf++;
            int endfin = (frames > 0 && std::isfinite(out[frames - 1])) ? 1 : 0;
            fprintf(csv, "%s,%s,%s,%s,%d,%lld,%lld,%lld,%lld,%d,%lld,%d\n", revn[li], nchains[ci],
                    mo ? "offline" : "live441", kinds[ki], rc, (long long)frames, (long long)first,
                    (long long)last, (long long)cnt, endfin, (long long)nd, dnf);
            libs[li]->destroy(h);
        }
        fclose(csv);
        printf("naninf done\n");
    } else if (mode == "cap4096") {
        // (c) API-level >4096 live detections: 0.05 RMS hiss + hits every
        // 350 ms (amp 0.9, snap+thump as 1ns-60), streamed per block (no whole
        // signal kept). rev2 (unbounded store) is ground truth for total fires;
        // rev6 (cap 4096, drop-oldest) must return the newest 4096, in order.
        FILE* log = fopen(argv[4], "w");
        int sr = 44100, blk = 441;
        double spacing = getenv("SPACING") ? atof(getenv("SPACING")) : 0.350;
        double maxs = getenv("MAXS") ? atof(getenv("MAXS")) : 2400.0;
        chain_t* c2 = l2.create("hit_detect", sr, 1, blk);
        chain_t* c6 = l6.create("hit_detect", sr, 1, blk);
        if (!c2 || !c6) { fprintf(log, "create failed c2=%p c6=%p\n", (void*)c2, (void*)c6); fclose(log); return 1; }
        Rng rhiss(42);
        std::vector<det_t> d2all; d2all.reserve(8192);
        std::vector<det_t> tmp(8192);
        const int64_t hitlen = (int64_t)(0.09 * sr);
        const int64_t spacing_smp = (int64_t)(spacing * sr);
        const int64_t base0 = (int64_t)(0.4 * sr);
        // hit k occupies [base0 + k*spacing_smp, +hitlen); pre-generate per hit
        std::vector<float> hitbuf(hitlen);
        int64_t hitbuf_k = -1;
        int64_t p = 0;
        int64_t maxframes = (int64_t)(sr * maxs);
        int64_t snap_size = 0;
        while (p < maxframes) {
            int64_t n = std::min<int64_t>(blk, maxframes - p);
            std::vector<float> b(n);
            for (int64_t i = 0; i < n; i++) b[i] = (float)(0.05 * rhiss.gauss());
            // hits overlapping this block (spacing > hitlen: at most 2 ranges)
            int64_t k0 = (p - base0 - hitlen) / spacing_smp; if (k0 < 0) k0 = 0;
            for (int64_t k = k0;; k++) {
                int64_t pk = base0 + k * spacing_smp;
                if (pk >= p + n) break;
                if (pk + hitlen <= p) continue;
                if (hitbuf_k != k) {
                    Rng rh2(1000 + k);
                    for (int64_t j = 0; j < hitlen; j++) {
                        double t = (double)j / sr;
                        double x = 0.8 * (0.7 * rh2.gauss() * exp(-t / 0.008) + 0.9 * sin(2 * M_PI * 140.0 * t) * exp(-t / 0.03));
                        hitbuf[j] = (float)x;
                    }
                    hitbuf_k = k;
                }
                for (int64_t g = std::max(p, pk); g < std::min(p + n, pk + hitlen); g++) {
                    double v = b[g - p] + hitbuf[g - pk];
                    if (v > 1) v = 1; if (v < -1) v = -1;
                    b[g - p] = (float)v;
                }
            }
            std::vector<float> b2 = b;
            l2.process(c2, b.data(), n);
            l6.process(c6, b2.data(), n);
            p += n;
            if (p % (sr * 5) < blk) { // poll ~every 5 s
                std::vector<det_t> big(20000);
                int64_t kk = l2.detections(c2, 0, big.data(), 20000);
                if (kk >= 20000) { fprintf(log, "rev2 store overflow of fetch buffer\n"); break; }
                d2all.assign(big.begin(), big.begin() + kk);
                if ((int64_t)d2all.size() >= 4096 + 100 && snap_size == 0) {
                    std::vector<det_t> d6s(8192);
                    int64_t k6s = l6.detections(c6, 0, d6s.data(), 8192);
                    snap_size = k6s;
                    fprintf(log, "snapshot at %lld s audio: rev2 fires=%lld rev6 returned=%lld rev6[0].time=%.6f rev2[size-4096].time=%.6f\n",
                            (long long)(p / sr), (long long)d2all.size(), (long long)k6s,
                            k6s ? d6s[0].time_s : -1.0, d2all[d2all.size() - 4096].time_s);
                }
                fprintf(log, "progress: %lld s audio, rev2 fires=%lld\n", (long long)(p / sr), (long long)d2all.size());
                fflush(log);
                if ((int64_t)d2all.size() >= 4600) break;
            }
        }
        int64_t hits_fed = (p - base0) / spacing_smp;
        fprintf(log, "stream done: %.1f s audio, hits fed=%lld, rev2 fires=%lld\n",
                (double)p / sr, (long long)hits_fed, (long long)d2all.size());
        std::vector<det_t> d6(8192);
        int64_t k6 = l6.detections(c6, 0, d6.data(), 8192);
        int64_t N = d2all.size();
        int64_t tail = std::min<int64_t>(N, 4096);
        int match = 1; int64_t fdiff = -1;
        for (int64_t k = 0; k < std::min(k6, tail); k++) {
            det_t& a = d6[k]; det_t& b = d2all[N - tail + k];
            if (a.time_s != b.time_s || a.strength_db != b.strength_db || a.klass != b.klass) {
                match = 0; if (fdiff < 0) fdiff = k;
            }
        }
        fprintf(log, "final: rev6 returned=%lld rev2 total=%lld; rev6 == newest %lld of rev2: %d (first_diff=%lld)\n",
                (long long)k6, (long long)N, (long long)tail, match, (long long)fdiff);
        fprintf(log, "rev6[0].time=%.6f rev2[N-4096].time=%.6f rev6[last].time=%.6f rev2[N-1].time=%.6f\n",
                k6 ? d6[0].time_s : -1.0, N ? d2all[N - tail].time_s : -1.0,
                k6 ? d6[k6 - 1].time_s : -1.0, N ? d2all[N - 1].time_s : -1.0);
        l2.destroy(c2); l6.destroy(c6);
        fclose(log);
        printf("cap4096 done: rev2 fires=%lld rev6 returned=%lld match=%d\n", (long long)N, (long long)k6, match);
    }
    return 0;
}
