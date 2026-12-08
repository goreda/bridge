// 1ns-64: why does hit_detect miss test-hit 6 (T[6], onset 441784) of the
// ghost-class 1ns-58 signal at 88200 Hz. Diagnosis only, no src change.
// mode api:   dlopen rev7 libhushu.so, chain "hit_detect", rate x block table.
// mode trace: unit-level replica of HitDetectStage::process_block's frame loop
//             (verbatim logic) with per-frame gate logging; validated against
//             the API run's detections first.
#include <dlfcn.h>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <string>
#include <vector>
#include <algorithm>
#include "/tmp/rt62/signal_58_sr.hpp"

typedef struct { double time_s; double strength_db; int klass; } det_t;
typedef void chain_t;
struct Lib {
    void* dl = nullptr;
    chain_t* (*create)(const char*, int, int, int) = nullptr;
    void (*destroy)(chain_t*) = nullptr;
    void (*process)(chain_t*, float*, int64_t) = nullptr;
    int64_t (*detections)(chain_t*, int, det_t*, int64_t) = nullptr;
    bool load(const char* path) {
        dl = dlopen(path, RTLD_NOW | RTLD_LOCAL);
        if (!dl) { fprintf(stderr, "dlopen %s: %s\n", path, dlerror()); return false; }
        create = (decltype(create))dlsym(dl, "hushu_chain_create");
        destroy = (decltype(destroy))dlsym(dl, "hushu_chain_destroy");
        process = (decltype(process))dlsym(dl, "hushu_chain_process");
        detections = (decltype(detections))dlsym(dl, "hushu_chain_detections");
        return create && destroy && process && detections;
    }
};

int main(int argc, char** argv) {
    std::string mode = argv[1];
    if (mode == "api") {
        // argv: api LIB CSV
        Lib L; if (!L.load(argv[2])) return 2;
        FILE* csv = fopen(argv[3], "w");
        fprintf(csv, "sr,block,hit,onset,detected,offset_samples,ndets\n");
        const int rates[] = {44100, 48000, 82000, 84000, 88200, 90000, 92000, 96000};
        const int blks[] = {128, 441, 1024, 8192};
        for (int sr : rates) for (int blk : blks) {
            std::vector<float> hiss, ref; std::vector<int64_t> T;
            build_signal_58_sr(0, sr, hiss, ref, T);   // ghost class
            chain_t* c = L.create("hit_detect", sr, 1, blk);
            if (!c) { fprintf(csv, "%d,%d,,,create_null,,\n", sr, blk); continue; }
            int64_t N = ref.size();
            for (int64_t p = 0; p < N; p += blk) {
                int64_t n = std::min<int64_t>(blk, N - p);
                L.process(c, ref.data() + p, n);
            }
            std::vector<det_t> d(512);
            int64_t nd = L.detections(c, 0, d.data(), 512);
            for (int k = 1; k <= 8; k++) {   // the 8 test hits (skip T[0] prime)
                double t = (double)T[k] / sr;
                int64_t best = -1; double bd = 1e30;
                for (int64_t i = 0; i < nd; i++) {
                    double dd = std::fabs(d[i].time_s - t);
                    if (dd < bd) { bd = dd; best = i; }
                }
                int found = (best >= 0 && bd * sr <= 0.02 * sr) ? 1 : 0;
                fprintf(csv, "%d,%d,%d,%lld,%d,%lld,%lld\n", sr, blk, k, (long long)T[k], found,
                        best >= 0 ? (long long)llround((d[best].time_s - t) * sr) : 0LL, (long long)nd);
            }
            L.destroy(c);
        }
        fclose(csv);
        printf("api done\n");
    }
    return 0;
}
