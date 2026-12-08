// push_detection ring semantics (rev5 stage.hpp): cap 4096, drop oldest.
#include "core/stage.hpp"
#include <cstdio>
using namespace hushu;
int main() {
    std::vector<Detection> d;
    for (int i = 0; i < 5000; i++) push_detection(d, {(double)i, i * 0.5, i % 3});
    printf("size=%zu first=%g last=%g\n", d.size(), d.front().time_s, d.back().time_s);
    long bad = 0;
    for (size_t i = 0; i < d.size(); i++) if (d[i].time_s != 5000 - (long)d.size() + (long)i) bad++;
    printf("order_errors=%ld\n", bad);
    return 0;
}
