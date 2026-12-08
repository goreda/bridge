// TrailQ rev2 (deque+multiset) vs rev5 (ring+sorted vector): same inputs ->
// same (med, iqr) every step, including heavy duplicate values.
#include "stages/hit_detect.hpp"
#include <cstdio>
#include <vector>
using namespace hushu::stages;
int main() {
    unsigned long long s = 0x123456789abcdef0ULL;
    auto nx = [&]() { s ^= s >> 12; s ^= s << 25; s ^= s >> 27; return s * 0x2545F4914F6CDD1DULL; };
    TrailQ q(344);   // max(8, 2*44100/128) style window, odd size
    std::vector<double> hist;
    double med, iqr;
    for (int i = 0; i < 20000; i++) {
        double v;
        switch (nx() % 4) {   // 3/4 of draws from a tiny set -> many equal values
            case 0: case 1: case 2: v = (double)(nx() % 6); break;
            default: v = (double)(nx() % 1000000) / 1000.0; break;
        }
        bool ok = q.push(v, med, iqr);
        hist.push_back(v);
        if (ok) printf("%d %.17g %.17g\n", i, med, iqr);
        else printf("%d NA NA\n", i);
    }
    return 0;
}
