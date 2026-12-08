// Shared synthetic signal for the 1ns-55 probes: deterministic hiss plus
// tonbak-like hits of different strengths. No external data.
#pragma once
#include <cmath>
#include <cstdint>
#include <vector>
inline std::vector<float> probe_signal(int sr, double secs, const std::vector<std::pair<double,double>>& hits) {
    int n = (int)(secs * sr);
    std::vector<float> x(n);
    uint64_t ls = 12345;
    for (auto& v : x) {
        float acc = 0;
        for (int k = 0; k < 12; k++) { ls = ls * 6364136223846793005ull + 1442695040888963407ull; acc += (float)((ls >> 33) & 0xFFFFFF) / 8388608.0f - 1.0f; }
        v = acc * 0.01f / 3.464f;
    }
    uint64_t s2 = 99;
    auto unit = [&]() { float a = 0; for (int k = 0; k < 12; k++) { s2 = s2 * 6364136223846793005ull + 1442695040888963407ull; a += (float)((s2 >> 33) & 0xFFFFFF) / 8388608.0f - 1.0f; } return a / 3.464f; };
    for (auto& h : hits)
        for (int i = 0; i < (int)(0.05 * sr); i++) {
            double t = i / (double)sr;
            int idx = (int)(h.first * sr) + i;
            if (idx < n) x[idx] += (float)(h.second * (0.15 * sin(2 * M_PI * 80 * t) * exp(-t / 0.06) + 0.08 * unit() * exp(-t / 0.02)));
        }
    return x;
}
