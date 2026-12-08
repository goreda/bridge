// 1ns-65(c): non-finite input guard at the C boundary. NaN, +Inf, -Inf in
// the first, middle and last block, live and offline: the call returns -3,
// the block is left untouched, nothing is stored (detections unchanged), and
// later blocks keep finite output. Clean runs must be unaffected.
#include "hushu/hushu.h"
#include "core/registry.hpp"
#include <cmath>
#include <cstdio>
#include <cstring>
#include <vector>
namespace hushu { void register_builtin_stages(Registry&); }
static int fails = 0;
static void fill(std::vector<float>& b, uint64_t& s) {
    for (auto& v : b) { s = s * 6364136223846793005ULL + 1442695040888963407ULL; v = (float)(((int64_t)(s >> 33) % 2000) / 20000.0 - 0.05); }
}
static void run_live(const char* name, int nblk, int blk, int poison_blk, int poison_pos, float poison) {
    hushu_chain_t* c = hushu_chain_create("hit_detect;transient_restore_hd", 44100, 1, blk);
    if (!c) { fprintf(stderr, "FAIL %s: create\n", name); fails++; return; }
    uint64_t s = 7;
    int rc_seen = 0; bool touched = false, later_finite = true; bool other_rc_bad = false;
    for (int b = 0; b < nblk; b++) {
        std::vector<float> buf(blk);
        fill(buf, s);
        if (b == poison_blk) buf[poison_pos] = poison;
        std::vector<float> before = buf;
        int rc = hushu_chain_process(c, buf.data(), blk);
        if (b == poison_blk) {
            rc_seen = rc;
            if (std::memcmp(buf.data(), before.data(), sizeof(float) * blk) != 0) touched = true;
        } else {
            if (rc != 0) other_rc_bad = true;
            for (float v : buf) if (!std::isfinite(v)) later_finite = false;
        }
    }
    if (rc_seen != -3) { fprintf(stderr, "FAIL %s: poisoned block rc=%d, want -3\n", name, rc_seen); fails++; }
    if (touched) { fprintf(stderr, "FAIL %s: poisoned block was modified\n", name); fails++; }
    if (other_rc_bad) { fprintf(stderr, "FAIL %s: clean block rc != 0\n", name); fails++; }
    if (!later_finite) { fprintf(stderr, "FAIL %s: non-finite output after poisoned block\n", name); fails++; }
    // nothing stored: detections equal an all-clean run
    hushu_detection_t d1[64];
    int64_t n1 = hushu_chain_detections(c, 0, d1, 64);
    hushu_chain_destroy(c);
    hushu_chain_t* c2 = hushu_chain_create("hit_detect;transient_restore_hd", 44100, 1, blk);
    uint64_t s2 = 7;
    for (int b = 0; b < nblk; b++) { std::vector<float> buf(blk); fill(buf, s2); hushu_chain_process(c2, buf.data(), blk); }
    hushu_detection_t d2[64];
    int64_t n2 = hushu_chain_detections(c2, 0, d2, 64);
    if (n1 != n2 || (n1 > 0 && std::memcmp(d1, d2, sizeof(hushu_detection_t) * n1) != 0)) {
        fprintf(stderr, "FAIL %s: detections differ from clean run (%lld vs %lld)\n", name, (long long)n1, (long long)n2); fails++;
    }
    hushu_chain_destroy(c2);
}
static void run_offline(const char* name, int64_t at, float poison, int64_t frames) {
    hushu_chain_t* c = hushu_chain_create("hit_detect;transient_restore_hd", 44100, 1, 8192);
    std::vector<float> in(frames), out(frames, 123.0f);
    uint64_t s = 7;
    fill(in, s);
    in[at] = poison;
    int rc = hushu_chain_process_offline(c, in.data(), out.data(), frames);
    if (rc != -3) { fprintf(stderr, "FAIL %s: offline rc=%d, want -3\n", name, rc); fails++; }
    for (float v : out) if (v != 123.0f) { fprintf(stderr, "FAIL %s: offline out touched\n", name); fails++; break; }
    // clean run unaffected
    std::vector<float> in2(frames), out2(frames);
    uint64_t s3 = 7;
    fill(in2, s3);
    rc = hushu_chain_process_offline(c, in2.data(), out2.data(), frames);
    if (rc != 0) { fprintf(stderr, "FAIL %s: clean offline rc=%d\n", name, rc); fails++; }
    for (float v : out2) if (!std::isfinite(v)) { fprintf(stderr, "FAIL %s: clean offline non-finite\n", name); fails++; break; }
    hushu_chain_destroy(c);
}
int main() {
    hushu::register_builtin_stages(hushu::Registry::instance());
    const float nanv = 0.0f / 0.0f, pinf = 1.0f / 0.0f, ninf = -1.0f / 0.0f;
    const int NB = 100, BK = 441;
    const char* kind[3] = {"nan", "+inf", "-inf"};
    float pv[3] = {nanv, pinf, ninf};
    int blk_idx[3] = {0, NB / 2, NB - 1};
    const char* pos[3] = {"first", "middle", "last"};
    char nm[64];
    for (int k = 0; k < 3; k++)
        for (int pi = 0; pi < 3; pi++) {
            snprintf(nm, sizeof nm, "live %s %s-block", kind[k], pos[pi]);
            run_live(nm, NB, BK, blk_idx[pi], pi == 2 ? BK - 1 : 0, pv[k]);
        }
    int64_t FR = 132300;
    int64_t ats[3] = {0, FR / 2, FR - 1};
    for (int k = 0; k < 3; k++)
        for (int pi = 0; pi < 3; pi++) {
            snprintf(nm, sizeof nm, "offline %s %s-block", kind[k], pos[pi]);
            run_offline(nm, ats[pi], pv[k], FR);
        }
    if (fails == 0) printf("non-finite guard: OK (-3 live+offline, block untouched, later output finite)\n");
    return fails ? 1 : 0;
}
