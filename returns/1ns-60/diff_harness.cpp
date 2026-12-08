// 1ns-60 differential harness: rev2 vs rev5 hushu cores, live path only.
// Loads both libhushu.so via dlopen (RTLD_LOCAL) and runs identical inputs.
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
    void (*process)(chain_t*, float*, int64_t) = nullptr; // rev2: void, rev5: int (return ignored)
    int64_t (*detections)(chain_t*, int, det_t*, int64_t) = nullptr;
    const char* (*version)(void) = nullptr;
    bool load(const char* path) {
        dl = dlopen(path, RTLD_NOW | RTLD_LOCAL);
        if (!dl) { fprintf(stderr, "dlopen %s: %s\n", path, dlerror()); return false; }
        create = (decltype(create))dlsym(dl, "hushu_chain_create");
        destroy = (decltype(destroy))dlsym(dl, "hushu_chain_destroy");
        process = (decltype(process))dlsym(dl, "hushu_chain_process");
        detections = (decltype(detections))dlsym(dl, "hushu_chain_detections");
        version = (decltype(version))dlsym(dl, "hushu_version");
        return create && destroy && process && detections;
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

static void gen_special(std::vector<std::vector<float>>& ch, const std::string& kind, int sr) {
    int64_t n = ch[0].size();
    for (auto& c : ch)
        for (int64_t i = 0; i < n; i++) {
            if (kind == "silence") c[i] = 0.0f;
            else if (kind == "square") c[i] = ((i / 100) % 2) ? 0.999f : -0.999f;
            else if (kind == "dc") c[i] = 0.5f;
        }
    (void)sr;
}

struct CellResult {
    std::string cell, chain, signal, schedule;
    int seed, sr, channels, block;
    int64_t frames;
    int create_fail2 = 0, create_fail5 = 0;
    int bit_identical = 1;
    int64_t first_diff = -1;
    double max_abs = 0.0;
    int dets_stage = -1, dets2 = 0, dets5 = 0, dets_identical = 1;
    int64_t det_first_diff = -1;
    double det_max_dt = 0.0, det_max_ds = 0.0;
    std::string notes;
    FILE* logf = nullptr;
};

static void run_cell(CellResult& R, Lib& l2, Lib& l5, const char* chain,
                     const std::vector<std::vector<float>>& sig,
                     const std::vector<int64_t>& schedule, int create_block) {
    int nc = sig.size();
    int64_t frames = sig[0].size();
    std::vector<float> in(frames * nc), o2(frames * nc), o5(frames * nc);
    for (int64_t i = 0; i < frames; i++)
        for (int c = 0; c < nc; c++) in[i * nc + c] = sig[c][i];

    chain_t* c2 = l2.create(chain, R.sr, nc, create_block);
    chain_t* c5 = l5.create(chain, R.sr, nc, create_block);
    R.create_fail2 = !c2; R.create_fail5 = !c5;
    if (c2 && c5) {
        std::vector<float> b2(create_block * nc), b5(create_block * nc);
        int64_t p = 0; size_t si = 0;
        while (p < frames) {
            int64_t n = std::min<int64_t>(schedule[si++ % schedule.size()], frames - p);
            std::memcpy(b2.data(), in.data() + p * nc, sizeof(float) * n * nc);
            std::memcpy(b5.data(), in.data() + p * nc, sizeof(float) * n * nc);
            l2.process(c2, b2.data(), n);
            l5.process(c5, b5.data(), n);
            std::memcpy(o2.data() + p * nc, b2.data(), sizeof(float) * n * nc);
            std::memcpy(o5.data() + p * nc, b5.data(), sizeof(float) * n * nc);
            p += n;
        }
        for (int64_t i = 0; i < frames * nc; i++) {
            uint32_t a, b; std::memcpy(&a, &o2[i], 4); std::memcpy(&b, &o5[i], 4);
            double d = fabs((double)o2[i] - (double)o5[i]);
            if (d > R.max_abs) R.max_abs = d;
            if (a != b) { R.bit_identical = 0; if (R.first_diff < 0) R.first_diff = i; }
        }
        // detections per stage
        int nst = (strchr(chain, ';') ? 2 : 1);
        for (int st = 0; st < nst; st++) {
            std::vector<det_t> d2(20000), d5(20000);
            int64_t k2 = l2.detections(c2, st, d2.data(), 20000);
            int64_t k5 = l5.detections(c5, st, d5.data(), 20000);
            if (st == 0) { R.dets_stage = 0; R.dets2 = (int)k2; R.dets5 = (int)k5; }
            CellResult* DR = &R;   // single row per cell reports worst stage; per-stage detail in log
            int64_t kmax = std::max(k2, k5);
            int det_id = 1; int64_t fdiff = -1; double mdt = 0, mds = 0;
            for (int64_t k = 0; k < kmax; k++) {
                if (k >= k2 || k >= k5) { det_id = 0; if (fdiff < 0) fdiff = k; break; }
                double dt = fabs(d2[k].time_s - d5[k].time_s);
                double ds = fabs(d2[k].strength_db - d5[k].strength_db);
                if (dt > mdt) mdt = dt; if (ds > mds) mds = ds;
                if (d2[k].time_s != d5[k].time_s || d2[k].strength_db != d5[k].strength_db ||
                    d2[k].klass != d5[k].klass) { det_id = 0; if (fdiff < 0) fdiff = k; }
            }
            fprintf(R.logf, "  stage %d: dets rev2=%lld rev5=%lld identical=%d first_diff=%lld max_dt=%.3g max_ds=%.3g\n",
                   st, (long long)k2, (long long)k5, det_id, (long long)fdiff, mdt, mds);
            if (st == 0) { DR->dets_identical = det_id; DR->det_first_diff = fdiff; DR->det_max_dt = mdt; DR->det_max_ds = mds; }
            else if (!det_id) { DR->dets_identical = 0; DR->notes += "stage1_dets_differ;"; }
        }
    }
    if (c2) l2.destroy(c2);
    if (c5) l5.destroy(c5);
}

static void csv_row(FILE* f, const CellResult& R) {
    fprintf(f, "%s,%s,%d,%d,%d,%d,%s,%lld,%d,%d,%d,%lld,%.6g,%d,%d,%d,%lld,%.6g,%.6g,%s\n",
            R.cell.c_str(), R.chain.c_str(), R.seed, R.sr, R.channels, R.block,
            R.signal.c_str(), (long long)R.frames, R.create_fail2, R.create_fail5,
            R.bit_identical, (long long)R.first_diff, R.max_abs,
            R.dets2, R.dets5, R.dets_identical, (long long)R.det_first_diff,
            R.det_max_dt, R.det_max_ds, R.notes.c_str());
}

int main(int argc, char** argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s MODE ...\n", argv[0]); return 2; }
    std::string mode = argv[1];
    Lib l2, l5;
    if (!l2.load("/tmp/h60/build2/libhushu.so") || !l5.load("/tmp/h60/build5/libhushu.so")) return 2;
    fprintf(stderr, "rev2=%s rev5=%s\n", l2.version ? l2.version() : "?", l5.version ? l5.version() : "?");

    const char* chains[3] = {"hit_detect", "transient_restore_hd", "hit_detect;transient_restore_hd"};
    int srs[2] = {44100, 48000};
    int ncs[2] = {1, 2};
    int blocks[7] = {32, 100, 128, 441, 1000, 4096, 8192};

    if (mode == "grid") {
        // argv: grid seed0 seed1 csv log
        int s0 = atoi(argv[2]), s1 = atoi(argv[3]);
        FILE* csv = fopen(argv[4], "a"); FILE* log = fopen(argv[5], "a");
        for (int seed = s0; seed < s1; seed++)
        for (int ci = 0; ci < 3; ci++)
        for (int si = 0; si < 2; si++)
        for (int chi = 0; chi < 2; chi++)
        for (int bi = 0; bi < 7; bi++) {
            int sr = srs[si], nc = ncs[chi], blk = blocks[bi];
            int nhits = 5 + (seed * 2654435761u % 5);   // 5..9
            int64_t frames = (int64_t)(3.0 * sr);
            std::vector<std::vector<float>> sig(nc, std::vector<float>(frames));
            gen_hiss_hits(sig, sr, (uint64_t)seed, nhits);
            CellResult R; R.cell = "hiss_hits"; R.chain = chains[ci]; R.seed = seed;
            R.sr = sr; R.channels = nc; R.block = blk; R.signal = "hiss+hits"; R.schedule = "const";
            R.frames = frames; R.logf = log;
            fprintf(log, "cell seed=%d chain=%s sr=%d ch=%d blk=%d nhits=%d\n", seed, chains[ci], sr, nc, blk, nhits);
            run_cell(R, l2, l5, chains[ci], sig, {(int64_t)blk}, blk);
            csv_row(csv, R);
        }
        fclose(csv); fclose(log);
    } else if (mode == "special") {
        // argv: special csv log
        FILE* csv = fopen(argv[2], "a"); FILE* log = fopen(argv[3], "a");
        const char* kinds[3] = {"silence", "square", "dc"};
        for (int ki = 0; ki < 3; ki++)
        for (int ci = 0; ci < 3; ci++)
        for (int si = 0; si < 2; si++)
        for (int chi = 0; chi < 2; chi++)
        for (int bi = 0; bi < 7; bi++) {
            int sr = srs[si], nc = ncs[chi], blk = blocks[bi];
            int64_t frames = (int64_t)(3.0 * sr);
            std::vector<std::vector<float>> sig(nc, std::vector<float>(frames));
            gen_special(sig, kinds[ki], sr);
            CellResult R; R.cell = "special"; R.chain = chains[ci]; R.seed = -1;
            R.sr = sr; R.channels = nc; R.block = blk; R.signal = kinds[ki]; R.schedule = "const";
            R.frames = frames; R.logf = log;
            fprintf(log, "cell special=%s chain=%s sr=%d ch=%d blk=%d\n", kinds[ki], chains[ci], sr, nc, blk);
            run_cell(R, l2, l5, chains[ci], sig, {(int64_t)blk}, blk);
            csv_row(csv, R);
        }
        fclose(csv); fclose(log);
    } else if (mode == "varsched") {
        // argv: varsched csv log ; create block 8192, cycling schedule
        FILE* csv = fopen(argv[2], "a"); FILE* log = fopen(argv[3], "a");
        std::vector<int64_t> sched = {32, 100, 128, 441, 1000, 4096, 8192};
        for (int seed = 2000; seed < 2004; seed++)
        for (int ci = 0; ci < 3; ci++)
        for (int si = 0; si < 2; si++)
        for (int chi = 0; chi < 2; chi++) {
            int sr = srs[si], nc = ncs[chi];
            int64_t frames = (int64_t)(3.0 * sr);
            std::vector<std::vector<float>> sig(nc, std::vector<float>(frames));
            gen_hiss_hits(sig, sr, (uint64_t)seed, 5 + (seed % 5));
            CellResult R; R.cell = "varsched"; R.chain = chains[ci]; R.seed = seed;
            R.sr = sr; R.channels = nc; R.block = 8192; R.signal = "hiss+hits"; R.schedule = "var";
            R.frames = frames; R.logf = log;
            fprintf(log, "cell varsched seed=%d chain=%s sr=%d ch=%d\n", seed, chains[ci], sr, nc);
            run_cell(R, l2, l5, chains[ci], sig, sched, 8192);
            csv_row(csv, R);
        }
        fclose(csv); fclose(log);
    } else if (mode == "ring") {
        // argv: ring spacing_ms nhits csv log
        double spacing_ms = atof(argv[2]); int nhits = atoi(argv[3]);
        FILE* csv = fopen(argv[4], "a"); FILE* log = fopen(argv[5], "a");
        int sr = 44100, nc = 1, blk = 128;
        int64_t frames = (int64_t)(sr * (0.5 + nhits * spacing_ms / 1000.0 + 0.5));
        std::vector<std::vector<float>> sig(nc, std::vector<float>(frames, 0.0f));
        Rng r(42);
        for (int64_t i = 0; i < frames; i++) sig[0][i] = (float)(0.05 * r.gauss());
        for (int k = 0; k < nhits; k++) {
            int64_t p = (int64_t)(0.4 * sr + k * spacing_ms * sr / 1000.0);
            if (p >= frames - 1) break;
            double amp = 0.8, thump_f = 140.0;
            int len = (int)(0.09 * sr);
            Rng rh(1000 + k);
            for (int j = 0; j < len && p + j < frames; j++) {
                double t = (double)j / sr;
                double v = amp * (0.7 * rh.gauss() * exp(-t / 0.008) + 0.9 * sin(2 * M_PI * thump_f * t) * exp(-t / 0.03));
                double nv = sig[0][p + j] + v;
                sig[0][p + j] = (float)(nv > 1 ? 1 : (nv < -1 ? -1 : nv));
            }
        }
        chain_t* c2 = l2.create("hit_detect", sr, nc, blk);
        chain_t* c5 = l5.create("hit_detect", sr, nc, blk);
        std::vector<det_t> d2(30000), d5(30000);
        int64_t k2 = -1, k5 = -1;
        if (c2 && c5) {
            std::vector<float> b2(blk), b5(blk);
            for (int64_t p = 0; p < frames; p += blk) {
                int64_t n = std::min<int64_t>(blk, frames - p);
                for (int64_t i = 0; i < n; i++) b2[i] = b5[i] = sig[0][p + i];
                l2.process(c2, b2.data(), n);
                l5.process(c5, b5.data(), n);
            }
            k2 = l2.detections(c2, 0, d2.data(), 30000);
            k5 = l5.detections(c5, 0, d5.data(), 30000);
        }
        fprintf(log, "ring spacing_ms=%g nhits=%d rev2_dets=%lld rev5_dets=%lld\n",
                spacing_ms, nhits, (long long)k2, (long long)k5);
        // rev5 should hold the LAST min(k2,4096) of rev2
        int64_t tail = std::min<int64_t>(k2, 4096);
        int match = 1; int64_t fdiff = -1;
        for (int64_t k = 0; k < tail; k++) {
            int64_t i2 = k2 - tail + k;
            if (d2[i2].time_s != d5[k].time_s || d2[i2].strength_db != d5[k].strength_db || d2[i2].klass != d5[k].klass) {
                match = 0; if (fdiff < 0) fdiff = k;
            }
        }
        fprintf(log, "ring tail match (rev5 == last %lld of rev2): %d first_diff=%lld\n",
                (long long)tail, match, (long long)fdiff);
        fprintf(csv, "ring,hit_detect,42,%d,%d,%d,hits_dense,%lld,0,0,-1,-1,0,%lld,%lld,%d,%lld,0,0,ring_full_tail_match=%d;\n",
                sr, nc, blk, (long long)frames, (long long)k2, (long long)k5, match, (long long)fdiff, match);
        if (c2) l2.destroy(c2);
        if (c5) l5.destroy(c5);
        fclose(csv); fclose(log);
    }
    return 0;
}
