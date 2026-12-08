// Wrapper test (1ns-57) for wrappers/gorav/hushu_gorav.hpp, built and run
// on Linux with g++ only: the header is self-contained (hushu.h + std), no
// gorav types are needed.
//
// ctest cases (argv[1]):
//   create   construction guards: block_frames outside 32..8192 or a failed
//            core create leaves ok() false with the reason as a plain value
//   process  normal block output equals the direct C-ABI path bit for bit;
//            an oversize block leaves the PCM untouched and bumps the
//            host-readable failure counters
//   hash     (not a ctest case) write a deterministic processed signal to
//            stdout as raw s16le, for the rev4 bit-identity comparison
#include "../../wrappers/gorav/hushu_gorav.hpp"
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

static const int kSR = 44100;
static const int kCh = 2;
static const int kBlk = 512;

// Deterministic stereo signal: two sines plus a transient per second,
// quantized to s16 the way a decoder would deliver it.
static std::vector<int16_t> make_signal(double seconds) {
    int64_t n = (int64_t)(seconds * kSR);
    std::vector<int16_t> pcm((size_t)n * kCh);
    for (int64_t i = 0; i < n; i++) {
        double t = (double)i / kSR;
        double v = 0.3 * std::sin(2 * M_PI * 220 * t) + 0.2 * std::sin(2 * M_PI * 3000 * t);
        double ph = t - std::floor(t);
        if (ph < 0.01) v += 0.8 * std::exp(-ph * 800) * std::sin(2 * M_PI * 4000 * t);
        pcm[(size_t)i * 2] = (int16_t)(v * 30000.0);
        pcm[(size_t)i * 2 + 1] = (int16_t)(v * 0.8 * 30000.0);
    }
    return pcm;
}

// The wrapper's conversion around the direct C ABI, for comparison.
static void reference_block(hushu_chain_t* c, int16_t* pcm, int64_t frames, float* buf) {
    for (int64_t i = 0; i < frames * kCh; i++) buf[i] = (float)pcm[i] / 32768.0f;
    if (hushu_chain_process(c, buf, frames) != 0) { fprintf(stderr, "ref process failed\n"); }
    (void)c;
    for (int64_t i = 0; i < frames * kCh; i++) {
        float v = buf[i] * 32767.0f;
        v = v > 32767.0f ? 32767.0f : (v < -32768.0f ? -32768.0f : v);
        pcm[i] = (int16_t)(v >= 0 ? v + 0.5f : v - 0.5f);
    }
}

static int test_create() {
    gorav::HushuBlock b16("transient_restore_hd", kSR, kCh, 16);
    if (b16.ok()) { fprintf(stderr, "block_frames 16 accepted\n"); return 1; }
    if (b16.createError() != gorav::HushuBlock::kCreateBadBlockFrames) {
        fprintf(stderr, "block_frames 16: createError %d\n", b16.createError()); return 1;
    }
    gorav::HushuBlock b9000("transient_restore_hd", kSR, kCh, 9000);
    if (b9000.ok()) { fprintf(stderr, "block_frames 9000 accepted\n"); return 1; }
    if (b9000.createError() != gorav::HushuBlock::kCreateBadBlockFrames) {
        fprintf(stderr, "block_frames 9000: createError %d\n", b9000.createError()); return 1;
    }
    gorav::HushuBlock bBad("no_such_stage", kSR, kCh, kBlk);
    if (bBad.ok()) { fprintf(stderr, "bad config accepted\n"); return 1; }
    if (bBad.createError() != gorav::HushuBlock::kCreateFailed) {
        fprintf(stderr, "bad config: createError %d\n", bBad.createError()); return 1;
    }
    if (std::strlen(gorav::HushuBlock::createErrorText(b9000.createError())) == 0) {
        fprintf(stderr, "createErrorText empty\n"); return 1;
    }
    gorav::HushuBlock bOk("transient_restore_hd", kSR, kCh, kBlk);
    if (!bOk.ok()) { fprintf(stderr, "valid create rejected\n"); return 1; }
    if (bOk.createError() != gorav::HushuBlock::kCreateOk) { fprintf(stderr, "createError != ok\n"); return 1; }
    if (bOk.failedBlocks() != 0 || bOk.lastError() != 0) { fprintf(stderr, "counters dirty at create\n"); return 1; }
    if (bOk.delayFrames() != 2048) { fprintf(stderr, "delayFrames %lld\n", (long long)bOk.delayFrames()); return 1; }
    if (bOk.prepassOnly()) { fprintf(stderr, "prepassOnly true for live chain\n"); return 1; }
    // A failed wrapper processes nothing and counts nothing.
    std::vector<int16_t> pcm = make_signal(0.1);
    std::vector<int16_t> keep = pcm;
    b9000.process(pcm.data(), (int64_t)pcm.size() / kCh);
    if (pcm != keep) { fprintf(stderr, "failed wrapper touched PCM\n"); return 1; }
    printf("create guards: OK (16 and 9000 -> bad-block-frames, bad config -> create-failed)\n");
    return 0;
}

static int test_process() {
    const char* cfg = "hit_detect;transient_restore_hd";
    gorav::HushuBlock w(cfg, kSR, kCh, kBlk);
    if (!w.ok()) { fprintf(stderr, "create failed\n"); return 1; }
    hushu_chain_t* ref = hushu_chain_create(cfg, kSR, kCh, kBlk);
    if (!ref) { fprintf(stderr, "ref create failed\n"); return 1; }
    std::vector<float> buf((size_t)kBlk * kCh);

    // Normal blocks: wrapper output must equal the direct C-ABI path exactly.
    std::vector<int16_t> a = make_signal(1.0), b = a;
    for (size_t p = 0; p + kBlk * kCh <= a.size(); p += (size_t)kBlk * kCh) {
        w.process(a.data() + p, kBlk);
        reference_block(ref, b.data() + p, kBlk, buf.data());
    }
    if (a != b) { fprintf(stderr, "normal blocks differ from direct ABI path\n"); return 1; }
    if (w.failedBlocks() != 0 || w.lastError() != 0) { fprintf(stderr, "false failure counted\n"); return 1; }
    printf("normal blocks: identical to direct C-ABI path (%zu samples)\n", a.size());

    // Oversize block: PCM untouched, counter bumps, lastError -1.
    std::vector<int16_t> big((size_t)(kBlk + 1) * kCh);
    for (size_t i = 0; i < big.size(); i++) big[i] = (int16_t)((i * 2654435761u) >> 17);
    std::vector<int16_t> keep = big;
    w.process(big.data(), kBlk + 1);
    if (big != keep) { fprintf(stderr, "oversize block modified PCM\n"); return 1; }
    if (w.lastError() != -1) { fprintf(stderr, "oversize: lastError %d\n", w.lastError()); return 1; }
    if (w.failedBlocks() != 1) { fprintf(stderr, "oversize: failedBlocks %lld\n", (long long)w.failedBlocks()); return 1; }
    w.process(big.data(), kBlk + 1);
    if (w.failedBlocks() != 2) { fprintf(stderr, "second oversize: failedBlocks %lld\n", (long long)w.failedBlocks()); return 1; }

    // A good block after failures still works and clears lastError.
    std::vector<int16_t> c1 = make_signal(0.05), c2 = c1;
    c1.resize((size_t)kBlk * kCh);
    c2.resize((size_t)kBlk * kCh);
    w.process(c1.data(), kBlk);
    reference_block(ref, c2.data(), kBlk, buf.data());
    if (c1 != c2) { fprintf(stderr, "post-failure block differs\n"); return 1; }
    if (w.lastError() != 0 || w.failedBlocks() != 2) { fprintf(stderr, "counters wrong after recovery\n"); return 1; }
    printf("oversize block: PCM untouched, failedBlocks=2, lastError recovers to 0\n");
    hushu_chain_destroy(ref);
    return 0;
}

int main(int argc, char** argv) {
    std::string mode = argc > 1 ? argv[1] : "";
    if (mode == "create") return test_create();
    if (mode == "process") return test_process();
    if (mode == "hash") {
        gorav::HushuBlock w("hit_detect;transient_restore_hd", kSR, kCh, kBlk);
        if (!w.ok()) return 1;
        std::vector<int16_t> pcm = make_signal(5.0);
        for (size_t p = 0; p + kBlk * kCh <= pcm.size(); p += (size_t)kBlk * kCh)
            w.process(pcm.data() + p, kBlk);
        if (w.failedBlocks() != 0) return 1;
        fwrite(pcm.data(), 2, pcm.size(), stdout);
        return 0;
    }
    fprintf(stderr, "usage: test_gorav_wrapper create|process|hash\n");
    return 2;
}
