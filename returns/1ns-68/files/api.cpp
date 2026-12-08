#include "../include/hushu/hushu.h"
#include "chain.hpp"
#include "registry.hpp"
#include <new>
#include <cstdint>
#include <cmath>

using hushu::Chain;
using hushu::Registry;
using hushu::parse_config;

struct hushu_chain {
    Chain chain;
    hushu_chain(int sr, int ch, int blk) : chain(sr, ch, blk) {}
};

extern "C" {

const char* hushu_version(void) { return "8.0.0-dev (Linux build, portable FFT)"; }

hushu_chain_t* hushu_chain_create(const char* config, int sample_rate, int channels, int block_frames) {
    if (!config || sample_rate <= 0 || channels < 1 || channels > 8 || block_frames < 32) return nullptr;
    try {
        auto specs = parse_config(config);
        if (specs.empty()) return nullptr;
        hushu_chain_t* h = new hushu_chain(sample_rate, channels, block_frames);
        for (auto& sp : specs) h->chain.add_stage(Registry::instance().create(sp.name, sp.params));
        // (c) reject blocks above the strictest live stage's history capacity
        int64_t lim = INT64_MAX;
        for (int i = 0; i < h->chain.n_stages(); i++) {
            int64_t m = h->chain.stage(i)->maxBlockFrames(sample_rate);
            if (m < lim) lim = m;
        }
        if ((int64_t)block_frames > lim) { delete h; return nullptr; }
        // (1ns-68) and below the strictest live stage's minimum (default 0)
        int64_t flo = 0;
        for (int i = 0; i < h->chain.n_stages(); i++) {
            int64_t m = h->chain.stage(i)->minBlockFrames(sample_rate);
            if (m > flo) flo = m;
        }
        if ((int64_t)block_frames < flo) { delete h; return nullptr; }
        h->chain.finalize();
        return h;
    } catch (...) {
        return nullptr;
    }
}

void hushu_chain_destroy(hushu_chain_t* chain) { delete chain; }

int hushu_chain_has_prepass(const hushu_chain_t* chain) { return chain && chain->chain.has_prepass() ? 1 : 0; }

int64_t hushu_chain_delay_frames(const hushu_chain_t* chain) { return chain ? chain->chain.delay_frames() : 0; }

int hushu_chain_process(hushu_chain_t* chain, float* interleaved, int64_t frames) {
    if (!chain || !interleaved || frames < 0) return -1;
    // (1ns-65) Refuse non-finite input before any stage sees it: IIR filter
    // states (SosFilter w_) and envelope states (env_state_) never flush a
    // NaN/Inf, so one bad sample would poison all later output (1ns-63b).
    // The block is left untouched and nothing is stored.
    int64_t total = frames * chain->chain.channels();
    for (int64_t i = 0; i < total; i++)
        if (!std::isfinite(interleaved[i])) return -3;
    try {
        return chain->chain.process(interleaved, frames);
    } catch (...) {
        return -2;   // no exception crosses the C boundary
    }
}

int hushu_chain_process_offline(hushu_chain_t* chain, const float* in, float* out, int64_t frames) {
    if (!chain || !in || !out || frames < 0) return -1;
    // (1ns-65) Same non-finite guard as hushu_chain_process: return -3 with
    // out untouched and nothing stored.
    int64_t total = frames * chain->chain.channels();
    for (int64_t i = 0; i < total; i++)
        if (!std::isfinite(in[i])) return -3;
    try {
        chain->chain.process_offline(in, out, frames);
        return 0;
    } catch (...) {
        return -2;
    }
}

int64_t hushu_chain_detections(hushu_chain_t* chain, int stage_index, hushu_detection_t* out, int64_t max_count) {
    if (!chain || stage_index < 0 || stage_index >= chain->chain.n_stages()) return 0;
    const auto& dets = chain->chain.stage(stage_index)->detections();
    int64_t n = 0;
    for (const auto& d : dets) {
        if (out && n < max_count) out[n] = {d.time_s, d.strength_db, d.klass};
        n++;
    }
    return n;
}

} // extern "C"
