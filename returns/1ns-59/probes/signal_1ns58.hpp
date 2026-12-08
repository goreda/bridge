// 1ns-59: exact rebuild of the 1ns-58 matrix signal (same LCGs, same recipe,
// same calibrated class amplitudes; see 1ns-58 calibration_notes.txt).
// cls: 0 ghost (lo x0.0, hi x0.3), 1 medium (lo x0.07, hi x0.3), 2 deep (1,1).
// T gets the hit start list: index 0 = priming hit, 1..8 = test hits.
#pragma once
#include <vector>
#include <cmath>
#include <cstdint>
struct Rng58 {
    uint64_t s;
    float u() { float a = 0; for (int k = 0; k < 12; k++) { s = s * 6364136223846793005ull + 1442695040888963407ull; a += (float)((s >> 33) & 0xFFFFFF) / 8388608.0f - 1.0f; } return a / 3.464f; }
};
inline void build_signal_58(int cls, std::vector<float>& hiss, std::vector<float>& ref, std::vector<int64_t>& T) {
    const int SR = 44100, N = 8 * SR, HITLEN = (int)(0.05 * SR);
    const int64_t PRIME = 44160, BASE = 88320, SPACE = 26496;
    const int offs[8] = {0, 18, 37, 55, 73, 92, 110, 127};
    double lo_s = cls == 0 ? 0.0 : (cls == 1 ? 0.07 : 1.0);
    double hi_s = cls == 2 ? 1.0 : 0.3;
    hiss.assign(N, 0.0f);
    Rng58 r{12345};
    for (auto& v : hiss) v = r.u() * 0.01f;
    ref = hiss;
    Rng58 hr{99};
    T.clear();
    T.push_back(PRIME);
    for (int k = 0; k < 8; k++) T.push_back(BASE + SPACE * k + offs[k]);
    for (size_t hi = 0; hi < T.size(); hi++) {
        double ls_ = 1.0, hs_ = 1.0;
        if (hi > 0) { ls_ = lo_s; hs_ = hi_s; }
        for (int i = 0; i < HITLEN; i++) {
            double t = i / (double)SR;
            int64_t idx = T[hi] + i;
            if (idx < N) ref[idx] += (float)(0.15 * ls_ * sin(2 * M_PI * 80 * t) * exp(-t / 0.06) + 0.08 * hs_ * hr.u() * exp(-t / 0.02));
        }
    }
}
