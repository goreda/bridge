// 1ns-70: one-line probes for header promises with NO covering ctest.
#include "hushu/hushu.h"
#include <cstdio>
#include <cstring>
#include <cmath>
#include <vector>
int main() {
    // P1: unknown stage name -> NULL
    printf("P1 unknown stage -> NULL: %s\n", hushu_chain_create("no_such_stage", 44100, 2, 512) == nullptr ? "OK" : "FAIL");
    // P2: bad parameter value -> NULL
    printf("P2 bad param -> NULL: %s\n", hushu_chain_create("transient_restore_hd:pre_ms=abc", 44100, 2, 512) == nullptr ? "OK" : "FAIL(nonnull)");
    // P3: oversize block leaves the buffer untouched (not just -1)
    hushu_chain_t* c = hushu_chain_create("hit_detect", 44100, 1, 512);
    std::vector<float> b(513); for (int i = 0; i < 513; i++) b[i] = (float)i;
    std::vector<float> before = b;
    int r = hushu_chain_process(c, b.data(), 513);
    printf("P3 oversize untouched: %s\n", (r == -1 && memcmp(b.data(), before.data(), sizeof(float) * 513) == 0) ? "OK" : "FAIL");
    hushu_chain_destroy(c);
    // P4: detections store bounded at 4096, OLDEST dropped
    c = hushu_chain_create("hit_detect", 44100, 1, 8192);
    const int sr = 44100; const int64_t frames = 600LL * sr;  // 600 s, thump every 100 ms -> ~6000 hits
    std::vector<float> sig(frames, 0.0f);
    unsigned long long lcg = 99;
    for (int64_t i = 0; i < frames; i++) { lcg = lcg * 6364136223846793005ull + 1442695040888963407ull; sig[i] = 0.01f * ((float)((lcg >> 33) & 0xFFFFFF) / 8388608.0f - 1.0f); }
    for (int64_t p = sr / 2; p + 1200 < frames; p += (int64_t)(0.100 * sr))
        for (int j = 0; j < 1103; j++) {  // 25 ms: noise attack + 120 Hz thump tail
            lcg = lcg * 6364136223846793005ull + 1442695040888963407ull;
            float u = (float)((lcg >> 33) & 0xFFFFFF) / 8388608.0f - 1.0f;
            double t = j / (double)sr;
            sig[p + j] += (float)(0.8 * (0.7 * u * exp(-t / 0.008) + 0.9 * sin(2 * 3.14159265358979 * 120 * t) * exp(-t / 0.03)));
        }
    for (int64_t pos = 0; pos < frames; pos += 8192) {
        int64_t n = frames - pos < 8192 ? frames - pos : 8192;
        std::vector<float> blk(sig.begin() + pos, sig.begin() + pos + n);
        hushu_chain_process(c, blk.data(), n);
    }
    std::vector<hushu_detection_t> d(5000);
    int64_t k = hushu_chain_detections(c, 0, d.data(), 5000);
    double expected_first = (0.5 + (7500 - 4096) * 0.012);
    printf("P4 4096 cap, oldest dropped: n=%lld first=%.3f s %s\n", (long long)k, d[0].time_s,
           (k == 4096 && d[0].time_s > 1.0) ? "OK" : "CHECK");
    hushu_chain_destroy(c);
    // P5: has_prepass 1 for v7 chain, 0 for live-only
    c = hushu_chain_create("v7", 44100, 2, 512);
    printf("P5 has_prepass(v7)=1: %s\n", (c && hushu_chain_has_prepass(c) == 1) ? "OK" : "FAIL");
    hushu_chain_destroy(c);
    c = hushu_chain_create("hit_detect;transient_restore_hd", 44100, 2, 512);
    printf("P5 has_prepass(live)=0: %s\n", (c && hushu_chain_has_prepass(c) == 0) ? "OK" : "FAIL");
    // P6: delay_frames = summed lookaheads (2048+2048), TR alone 2048
    printf("P6 delay_frames: hd;tr=%lld tr=%lld: %s\n", (long long)hushu_chain_delay_frames(c), 0LL,
           hushu_chain_delay_frames(c) == 4096 ? "OK" : "FAIL");
    hushu_chain_destroy(c);
    c = hushu_chain_create("transient_restore_hd", 44100, 1, 512);
    printf("P6 delay_frames(tr)=2048: %s\n", hushu_chain_delay_frames(c) == 2048 ? "OK" : "FAIL");
    hushu_chain_destroy(c);
    return 0;
}
