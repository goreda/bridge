// 1ns-55 item (d2): detector output vs block size. Same signal, same
// chain, different block sizes. Multiples of 128 (the hop) vs not.
#include "../../include/hushu/hushu.h"
#include "probe_common.hpp"
#include <algorithm>
#include <cstdio>
#include <map>
using namespace std;
int main() {
    const int sr = 44100;
    vector<pair<double,double>> hits = {{1.0, 1.0}, {1.5, 0.3}, {2.0, 1.0}, {2.5, 0.15}, {3.0, 0.6}, {3.5, 1.0}, {4.0, 1.0}};
    vector<float> x = probe_signal(sr, 5.0, hits);
    map<int, vector<hushu_detection_t>> res;
    map<int, vector<float>> outs;
    for (const char* cfg : {"hit_detect", "transient_restore_hd"}) {
        printf("chain %s\nblock, ndet, det_times_s(strength_db)\n", cfg);
        res.clear(); outs.clear();
        for (int blk : {128, 256, 512, 1024, 100, 160, 441, 480, 1000}) {
            hushu_chain_t* c = hushu_chain_create(cfg, sr, 1, blk);
            vector<float> y = x; y.resize(x.size() + 8192, 0.0f);
            for (size_t p = 0; p < y.size(); p += blk) hushu_chain_process(c, y.data() + p, min<size_t>(blk, y.size() - p));
            int64_t nd = hushu_chain_detections(c, 0, nullptr, 0);
            vector<hushu_detection_t> d(nd);
            hushu_chain_detections(c, 0, d.data(), nd);
            hushu_chain_destroy(c);
            res[blk] = d; outs[blk] = y;
            printf("%d%s, %lld,", blk, blk % 128 ? " (not x128)" : "", (long long)nd);
            for (auto& e : d) printf(" %.5f(%.2f)", e.time_s, e.strength_db);
            printf("\n");
        }
        auto same = [&](int a, int b) { if (res[a].size() != res[b].size()) return false; for (size_t i = 0; i < res[a].size(); i++) if (res[a][i].time_s != res[b][i].time_s || res[a][i].strength_db != res[b][i].strength_db) return false; return true; };
        bool m128 = same(128, 256) && same(128, 512) && same(128, 1024);
        bool non = same(128, 100) && same(128, 160) && same(128, 441) && same(128, 480) && same(128, 1000);
        auto md = [&](int a, int b) { double m = 0; auto& A = outs[a]; auto& B = outs[b]; for (size_t i = 0; i < A.size(); i++) m = max(m, (double)fabs(A[i] - B[i])); return m; };
        printf("detections identical across 128/256/512/1024: %s\n", m128 ? "yes" : "no");
        printf("detections identical to 128 for all of 100/160/441/480/1000: %s\n", non ? "yes" : "no");
        printf("max |audio(128) - audio(441)| = %.6g, vs 480 = %.6g, vs 1000 = %.6g, vs 1024 = %.6g\n", md(128, 441), md(128, 480), md(128, 1000), md(128, 1024));
    }
    return 0;
}
