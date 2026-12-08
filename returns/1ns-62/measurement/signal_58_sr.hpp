// 1ns-62: the 1ns-58 matrix signal generalized to any sample rate (same
// LCGs, same time-based recipe, positions scaled by sr/44100).
#pragma once
#include <vector>
#include <cmath>
#include <cstdint>
struct Rng58sr {
    uint64_t s;
    float u() { float a = 0; for (int k = 0; k < 12; k++) { s = s * 6364136223846793005ull + 1442695040888963407ull; a += (float)((s >> 33) & 0xFFFFFF) / 8388608.0f - 1.0f; } return a / 3.464f; }
};
inline void build_signal_58_sr(int cls, int sr, std::vector<float>& hiss, std::vector<float>& ref, std::vector<int64_t>& T) {
    const double SC = sr / 44100.0;
    const int64_t N = 8 * (int64_t)sr, HITLEN = (int64_t)(0.05 * sr);
    const int64_t PRIME = (int64_t)(44160 * SC), BASE = (int64_t)(88320 * SC), SPACE = (int64_t)(26496 * SC);
    const int offs[8] = {0, 18, 37, 55, 73, 92, 110, 127};
    double lo_s = cls == 0 ? 0.0 : (cls == 1 ? 0.07 : 1.0);
    double hi_s = cls == 2 ? 1.0 : 0.3;
    hiss.assign(N, 0.0f);
    Rng58sr r{12345};
    for (auto& v : hiss) v = r.u() * 0.01f;
    ref = hiss;
    Rng58sr hr{99};
    T.clear();
    T.push_back(PRIME);
    for (int k = 0; k < 8; k++) T.push_back(BASE + SPACE * k + (int64_t)(offs[k] * SC));
    for (size_t hi = 0; hi < T.size(); hi++) {
        double ls_ = 1.0, hs_ = 1.0;
        if (hi > 0) { ls_ = lo_s; hs_ = hi_s; }
        for (int64_t i = 0; i < HITLEN; i++) {
            double t = i / (double)sr;
            int64_t idx = T[hi] + i;
            if (idx < N) ref[idx] += (float)(0.15 * ls_ * sin(2 * M_PI * 80 * t) * exp(-t / 0.06) + 0.08 * hs_ * hr.u() * exp(-t / 0.02));
        }
    }
}
