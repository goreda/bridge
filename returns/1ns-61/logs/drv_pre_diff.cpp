// 1ns-61 (c): differential driver. Runs transient_restore_hd at pre_ms PRE
// over the 1ns-58 matrix signal (class CLS), block 441, stage driven
// directly (processed = hiss, reference = hiss + hits), emitted float
// samples to stdout. Same source builds against the rev5 and rev6 trees.
#include <vector>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <algorithm>
#include "src/stages/transient_restore_hd.cpp"
#include "signal_1ns58.hpp"
using namespace std;
using namespace hushu;
int main() {
    const int SR = 44100, N = 8 * SR, BLK = 441;
    double pre = atof(getenv("PRE"));
    int cls = atoi(getenv("CLS") ? getenv("CLS") : "2");
    vector<float> hiss, ref;
    vector<int64_t> T;
    build_signal_58(cls, hiss, ref, T);
    auto st = stages::make_transient_restore_hd(2000.0, 8000.0, pre, 8.0, 10.0);
    st->init(SR, 1);
    st->prepare(BLK);
    vector<float> y(N, 0.0f);
    for (int p = 0; p < N; p += BLK) {
        int n = min(BLK, N - p);
        vector<vector<float>> ch(1, vector<float>(hiss.begin() + p, hiss.begin() + p + n));
        vector<vector<float>> rb(1, vector<float>(ref.begin() + p, ref.begin() + p + n));
        BlockContext ctx; ctx.sr = SR; ctx.channels = 1; ctx.reference = &rb;
        int64_t e0 = 0; // absolute index of first emitted sample this block
        {   // replicate the stage emission offset without private access:
            static int64_t clock_ = 0; e0 = clock_ - 2048; clock_ += n; }
        st->process_block(ch, ctx);
        for (int i = 0; i < n; i++) { int64_t a = e0 + i; if (a >= 0 && a < N) y[a] = ch[0][i]; }
    }
    fwrite(y.data(), sizeof(float), N, stdout);
    return 0;
}
