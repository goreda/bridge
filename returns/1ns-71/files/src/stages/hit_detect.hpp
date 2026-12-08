// hit_detect: causal/streaming tonbak hit detector (port of the frozen
// Python hushu_lab/stages/hit_detect.py). Whitened, floor-relative, all
// thresholds robust z-scores; measured false-fire-free on loud flat hiss.
// Every constant is statistical; nothing is tuned per recording.
#pragma once
#include "../core/stage.hpp"
#include "../dsp/fft.hpp"
#include "../dsp/filters.hpp"
#include <memory>
#include <vector>

namespace hushu::stages {

// Sliding-window median/IQR over the last win values. Fixed-size: a ring
// for arrival order plus a sorted vector (capacity reserved at construction)
// replacing the old deque+multiset, whose node alloc/free broke the
// real-time rule. push() never allocates after construction. Selection is
// index-identical to the old sorted multiset, so outputs are unchanged.
class TrailQ {
public:
    explicit TrailQ(int win) : win_(win), ring_((size_t)win, 0.0) {
        sorted_.reserve((size_t)win + 1);
    }
    // returns false until >= 20 samples; then out = (median, IQR)
    bool push(double v, double& med, double& iqr);
private:
    int win_;
    std::vector<double> ring_;        // capacity win_, arrival order
    size_t head_ = 0, count_ = 0;
    std::vector<double> sorted_;      // same values, sorted
};

class HitDetector {
public:
    explicit HitDetector(int sr, int Nf = 2048, int hp = 128);
    // one call per hop; P = |rfft|^2 of the windowed frame, length Nf/2+1.
    // Returns true on fire; fire time = current frame end.
    bool process_frame(const float* P, double* zhi = nullptr, double* zlo = nullptr);
    double low_lift_db(const float* P) const;   // call right after process_frame
    int classify(double strength);              // 0 ghost, 1 medium, 2 deep

    int Nf = 2048, hp = 128, sr;
    int refine_back = 1543;                      // samples (35 ms @ 44.1k)
    int64_t frame = 0;
private:
    std::vector<int> lo_idx_, hi_idx_;
    double a_up_, a_down_;
    int burn_in_;
    TrailQ q_lo_, q_hi_;
    double spread_lo_, spread_hi_;
    double z_thr_ = 4.0, z_thump_min_ = 1.0;
    int min_gap_;
    std::vector<float> floor_;
    std::vector<float> refv_;          // per-hop scratch, sized nb in the ctor
    std::vector<std::vector<float>> past_;     // 5-row ring, oldest first
    int past_n_ = 0;
    int64_t last_fire_ = -1000000000;
    double strength_max_ = -1e30;
    bool first_ = true;
};

// Streaming stage wrapper: audio out = audio in delayed by the lookahead;
// detections accumulate for diagnostics.
class HitDetectStage : public Stage {
public:
    const char* name() const override { return "hit_detect"; }
    bool isLive() const override { return true; }
    int lookaheadFrames() const override { return 2048; }
    // envh_ history is Nf + 0.1*sr + 4096; a block must fit it after a shift.
    int64_t maxBlockFrames(int sr) const override { return 2048 + (int64_t)(0.1 * sr) + 4096; }
    void init(int sr, int channels) override;
    void prepare(int64_t block_frames) override;
    void process_block(std::vector<std::vector<float>>& ch, const BlockContext& ctx) override;
    const std::vector<Detection>& detections() const override { return dets_; }
private:
    int sr_ = 0, channels_ = 1;
    std::unique_ptr<HitDetector> det_;
    dsp::FFT fft_{2048};
    std::vector<float> win_;
    std::vector<float> frame_buf_;   // Nf samples of detection history
    std::vector<std::vector<float>> delay_line_;  // per channel, Nf samples
    int64_t clock_ = 0;
    std::vector<Detection> dets_;   // bounded: kMaxDetections, oldest dropped
    // per-block scratch, sized in prepare() (never allocated in process_block)
    std::vector<float> det_sig_, bp_, env_, x_, fr_, P_, merged_;
    std::vector<std::complex<float>> spec_;
    // refine: causal bandpass envelope of the detection signal
    std::unique_ptr<dsp::SosFilter> env_filt_;
    double env_a_ = 0.0, env_state_ = 0.0;
    std::vector<float> envh_;
    // envelope history kept across shifts: 2048 + refine_back (set in init)
    // so the refine window never clamps at t0_ (1ns-71)
    int64_t env_keep_ = 2048;
    int64_t t0_ = 0;
};

} // namespace hushu::stages
