// Real-time-rule test for the v8 live path (packet 1ns-54):
//   1. create() rejects block_frames above the stages' history capacity
//      (and below the minimum).
//   2. hushu_chain_process with frames > block_frames returns -1 instead
//      of throwing (no exception crosses the C boundary).
//   3. After create + one warm-up block, 1000 blocks of
//      hushu_chain_process perform ZERO heap allocations (global
//      operator-new counter). The signal carries clicks so the detector
//      fires, the TrailQ windows roll, the history buffers shift and the
//      bounded detections store is exercised during the counted run.
#include "hushu/hushu.h"
#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <new>
#include <vector>

static std::atomic<uint64_t> g_allocs{0};
static std::atomic<bool> g_count{false};

void* operator new(std::size_t n) {
    if (g_count.load(std::memory_order_relaxed)) g_allocs.fetch_add(1, std::memory_order_relaxed);
    void* p = std::malloc(n ? n : 1);
    if (!p) throw std::bad_alloc();
    return p;
}
void* operator new[](std::size_t n) {
    if (g_count.load(std::memory_order_relaxed)) g_allocs.fetch_add(1, std::memory_order_relaxed);
    void* p = std::malloc(n ? n : 1);
    if (!p) throw std::bad_alloc();
    return p;
}
void operator delete(void* p) noexcept { std::free(p); }
void operator delete[](void* p) noexcept { std::free(p); }
void operator delete(void* p, std::size_t) noexcept { std::free(p); }
void operator delete[](void* p, std::size_t) noexcept { std::free(p); }

int main() {
    const int sr = 44100, ch = 2, block = 512;

    // (c) create limits: minimum and per-stage history capacity
    if (hushu_chain_create("transient_restore_hd", sr, ch, 31) != nullptr) { fprintf(stderr, "block 31 accepted\n"); return 1; }
    if (hushu_chain_create("transient_restore_hd", sr, ch, 8192) == nullptr) { fprintf(stderr, "block 8192 rejected\n"); return 1; }
    if (hushu_chain_create("transient_restore_hd", sr, ch, 8193) != nullptr) { fprintf(stderr, "block 8193 accepted (TR limit 8192)\n"); return 1; }
    if (hushu_chain_create("hit_detect", sr, ch, 10554) == nullptr) { fprintf(stderr, "block 10554 rejected\n"); return 1; }
    if (hushu_chain_create("hit_detect", sr, ch, 10555) != nullptr) { fprintf(stderr, "block 10555 accepted (hit_detect limit 10554)\n"); return 1; }
    printf("create block_frames limits: OK (TR 8192, hit_detect 10554 @44.1k)\n");

    hushu_chain_t* c = hushu_chain_create("hit_detect;transient_restore_hd", sr, ch, block);
    if (!c) { fprintf(stderr, "create failed\n"); return 1; }

    // (b) oversize block: error code, no throw, no terminate
    std::vector<float> big((size_t)(block + 1) * ch, 0.0f);
    if (hushu_chain_process(c, big.data(), block + 1) != -1) { fprintf(stderr, "oversize block not rejected\n"); return 1; }
    if (hushu_chain_process(nullptr, big.data(), block) != -1) { fprintf(stderr, "null chain not rejected\n"); return 1; }
    printf("oversize/null block handling: OK (returns -1, no throw)\n");

    // (a) allocation counter: create + 1 warm-up + 1000 counted blocks
    std::vector<float> buf((size_t)block * ch);
    uint32_t lcg = 12345;
    auto fill = [&](int with_click) {
        for (int i = 0; i < block * ch; i++) {
            lcg = lcg * 1664525u + 1013904223u;
            buf[i] = ((int)(lcg >> 9) / 8388608.0f - 1.0f) * 0.02f;   // hiss
        }
        if (with_click)
            for (int k = 0; k < 8; k++) buf[k * ch] = buf[k * ch + 1] = 0.6f;  // hit
    };
    fill(1);
    if (hushu_chain_process(c, buf.data(), block) != 0) { fprintf(stderr, "warm-up failed\n"); return 1; }

    g_count.store(true);
    for (int k = 0; k < 1000; k++) {
        fill(k % 180 == 0 ? 1 : 0);
        if (hushu_chain_process(c, buf.data(), block) != 0) {
            g_count.store(false);
            fprintf(stderr, "process failed at block %d\n", k);
            return 1;
        }
    }
    g_count.store(false);
    uint64_t n = g_allocs.load();
    printf("allocations inside hushu_chain_process over 1000 blocks (after warm-up): %llu\n",
           (unsigned long long)n);
    hushu_chain_destroy(c);
    if (n != 0) { fprintf(stderr, "FAIL: %llu allocations\n", (unsigned long long)n); return 1; }
    printf("PASS: 0 allocations\n");
    return 0;
}
