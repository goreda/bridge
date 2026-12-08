// 1ns-61: the pre_ms clip-free bound guard. Bound from code constants:
// 2048 (emission lookahead) + 128 (hop) - (int)(0.035*sr) (refine_back)
// = 633 samples at 44.1 kHz (0.035*44100 = 1543.5 truncates to 1543),
// 496 at 48 kHz (10.33 ms).
// At/below the bound accepted, just above refused (create null at the C
// boundary, std::runtime_error naming the parameter and limit in C++).
#include "hushu/hushu.h"
#include "core/registry.hpp"
#include <cstdio>
#include <cstring>
#include <memory>
#include <stdexcept>
#include <string>
namespace hushu { void register_builtin_stages(Registry&); namespace stages { std::unique_ptr<Stage> make_transient_restore_hd(double,double,double,double,double); } }
static int fails = 0;
static void expect_chain(const char* cfg, int sr, bool ok) {
    hushu_chain_t* c = hushu_chain_create(cfg, sr, 1, 512);
    if ((c != nullptr) != ok) { fprintf(stderr, "FAIL: %s @%d: expected %s\n", cfg, sr, ok ? "accept" : "refuse"); fails++; }
    if (c) hushu_chain_destroy(c);
}
int main() {
    hushu::register_builtin_stages(hushu::Registry::instance());
    // C API, 44.1 kHz: bound 633 samples = 14.354 ms. 14.37 -> 633 samples
    // (at bound, accepted); 14.38 -> 634 (refused); 15 -> 661 (refused).
    expect_chain("transient_restore_hd", 44100, true);
    expect_chain("transient_restore_hd:pre_ms=0", 44100, true);
    expect_chain("transient_restore_hd:pre_ms=10", 44100, true);
    expect_chain("transient_restore_hd:pre_ms=14.37", 44100, true);
    expect_chain("transient_restore_hd:pre_ms=14.38", 44100, false);
    expect_chain("transient_restore_hd:pre_ms=15", 44100, false);
    expect_chain("transient_restore_hd:pre_ms=50", 44100, false);
    // C API, 48 kHz: bound 496 samples = 10.333 ms.
    expect_chain("transient_restore_hd:pre_ms=10.35", 48000, true);
    expect_chain("transient_restore_hd:pre_ms=10.36", 48000, false);
    // Error text names the parameter and the limit (C++ boundary).
    auto st = hushu::stages::make_transient_restore_hd(2000.0, 8000.0, 15.0, 8.0, 10.0);
    bool threw = false;
    try { st->init(44100, 1); }
    catch (const std::runtime_error& e) {
        threw = true;
        std::string m = e.what();
        if (m.find("pre_ms") == std::string::npos || m.find("633") == std::string::npos) {
            fprintf(stderr, "FAIL: error text does not name parameter and limit: %s\n", m.c_str()); fails++;
        } else printf("error text: %s\n", m.c_str());
    }
    if (!threw) { fprintf(stderr, "FAIL: pre_ms 15 @44.1k init did not throw\n"); fails++; }
    // At the bound a full run works: process some blocks at pre_ms 14.35.
    auto st2 = hushu::stages::make_transient_restore_hd(2000.0, 8000.0, 14.35, 8.0, 10.0);
    st2->init(44100, 1);
    st2->prepare(512);
    std::vector<std::vector<float>> ch(1, std::vector<float>(512, 0.0f));
    hushu::BlockContext ctx; ctx.sr = 44100; ctx.channels = 1;
    for (int b = 0; b < 20; b++) st2->process_block(ch, ctx);
    if (fails == 0) printf("pre_ms limit guard: OK (bound 633 @44.1k, 496 @48k)\n");
    return fails ? 1 : 0;
}
