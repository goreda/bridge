// Stage interface for the v8 core (plan section 4).
// Two kinds, one interface:
//  - pre-pass stages (isLive()==false): whole-file, non-causal allowed
//    (run_whole). They never run on the live path.
//  - live stages (isLive()==true): block in, same-size block out
//    (process_block), declared lookahead, audio delayed internally.
// Context is read-only side information; stages never touch each other's
// internals. Detection diagnostics are exposed for the bench.
#pragma once
#include <cstdint>
#include <map>
#include <string>
#include <vector>

namespace hushu {

struct Detection {
    double time_s;
    double strength_db;
    int klass;   // 0 ghost, 1 medium, 2 deep
};

// Per-block context handed to live stages.
struct BlockContext {
    int sr = 0;
    int channels = 0;
    // The unprocessed chain input for THIS block, deinterleaved per channel.
    // Empty when the stage is run standalone. Read-only.
    const std::vector<std::vector<float>>* reference = nullptr;
};

// Detections store bound (per stage). When full, the OLDEST detection is
// dropped (fixed ring semantics over a capped contiguous store).
constexpr size_t kMaxDetections = 4096;
inline void push_detection(std::vector<Detection>& d, const Detection& det) {
    if (d.size() >= kMaxDetections) d.erase(d.begin());
    d.push_back(det);
}

class Stage {
public:
    virtual ~Stage() = default;
    virtual const char* name() const = 0;
    virtual bool isLive() const = 0;          // false = pre-pass only
    virtual int lookaheadFrames() const { return 0; }
    virtual void init(int sr, int channels) { (void)sr; (void)channels; }

    // Called once by the chain after init: preallocate every per-block
    // scratch buffer for the live path. After prepare(), process_block
    // must not allocate for any block of up to block_frames.
    virtual void prepare(int64_t /*block_frames*/) {}

    // Largest block the stage's internal history buffers can hold at
    // this sample rate. The chain rejects block_frames above the
    // strictest live stage's limit in hushu_chain_create.
    virtual int64_t maxBlockFrames(int /*sr*/) const { return INT64_MAX; }

    // (1ns-68) Smallest block the stage accepts at this sample rate;
    // the chain rejects block_frames below the strictest live stage's
    // minimum in hushu_chain_create. Default 0 = no stage minimum (the
    // flat floor of 32 in hushu_chain_create still applies). hit_detect
    // and transient_restore_hd keep 0: since 1ns-67 the frame grid locks
    // to the stream, so blocks below the 128-sample hop are correct
    // (frames run once enough samples accumulate).
    virtual int64_t minBlockFrames(int /*sr*/) const { return 0; }

    // Pre-pass entry (whole file, per channel planes).
    virtual void run_whole(std::vector<std::vector<float>>& /*ch*/,
                           const std::vector<std::vector<float>>& /*ref*/) {}

    // Live entry: block in, block out, same size, per-channel planes.
    virtual void process_block(std::vector<std::vector<float>>& /*ch*/,
                               const BlockContext& /*ctx*/) {}

    virtual const std::vector<Detection>& detections() const {
        static const std::vector<Detection> empty;
        return empty;
    }
};

} // namespace hushu
