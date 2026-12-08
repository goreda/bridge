#include "fft.hpp"
#include <cmath>
#include <stdexcept>
#include <cstring>

#if defined(HUSHU_USE_VDSP)
#include <Accelerate/Accelerate.h>
#endif

namespace hushu::dsp {

static constexpr double PI = 3.14159265358979323846;

#if defined(HUSHU_USE_VDSP)
// vDSP backend. NOTE: written for Apple targets, not built or tested in the
// Linux bench environment. Uses the plain complex vDSP API (real data is
// carried with zero imaginary parts) to keep the packing rules trivial.
struct FFT::VdspState {
    FFTSetup setup = nullptr;
    vDSP_Length log2n = 0;
    std::vector<float> re, im;
    std::vector<float> ore, oim;
};
#endif

FFT::FFT(int n) : n_(n) {
    if (n < 2 || (n & (n - 1)) != 0) throw std::invalid_argument("FFT size must be a power of two");
#if defined(HUSHU_USE_VDSP)
    vd_ = new VdspState();
    vd_->log2n = (vDSP_Length)llround(log2((double)n));
    vd_->setup = vDSP_create_fftsetup(vd_->log2n, kFFTRadix2);
    if (!vd_->setup) { delete vd_; vd_ = nullptr; throw std::runtime_error("vDSP_create_fftsetup failed"); }
    vd_->re.assign(n, 0.f); vd_->im.assign(n, 0.f);
    vd_->ore.assign(n, 0.f); vd_->oim.assign(n, 0.f);
#else
    rev_.assign(n, 0);
    int bits = 0; while ((1 << bits) < n) bits++;
    for (int i = 0; i < n; i++) {
        int r = 0;
        for (int b = 0; b < bits; b++) r |= ((i >> b) & 1) << (bits - 1 - b);
        rev_[i] = r;
    }
    tw_.assign(n / 2, {0.f, 0.f});
    for (int k = 0; k < n / 2; k++)
        tw_[k] = std::complex<float>((float)cos(2.0 * PI * k / n), (float)-sin(2.0 * PI * k / n));
#endif
    buf_.assign(n, {0.f, 0.f});
    tmp_.assign(n, {0.f, 0.f});
    full_.assign(n, {0.f, 0.f});
}

FFT::~FFT() {
#if defined(HUSHU_USE_VDSP)
    if (vd_) { if (vd_->setup) vDSP_destroy_fftsetup(vd_->setup); delete vd_; }
#endif
}

void FFT::cfft(const std::complex<float>* in, std::complex<float>* out, bool inverse) {
#if defined(HUSHU_USE_VDSP)
    DSPSplitComplex a{(float*)vd_->re.data(), (float*)vd_->im.data()};
    DSPSplitComplex b{(float*)vd_->ore.data(), (float*)vd_->oim.data()};
    for (int i = 0; i < n_; i++) { vd_->re[i] = in[i].real(); vd_->im[i] = in[i].imag(); }
    vDSP_fft_zip(vd_->setup, &a, 1, vd_->log2n, inverse ? FFT_INVERSE : FFT_FORWARD);
    // we only ever use this with contiguous complex, copy through b not needed
    for (int i = 0; i < n_; i++) out[i] = {vd_->re[i], vd_->im[i]};
    if (inverse) {
        float s = 1.0f / (float)n_;
        for (int i = 0; i < n_; i++) out[i] *= s;
    }
    (void)b;
#else
    std::memcpy(tmp_.data(), in, sizeof(std::complex<float>) * (size_t)n_);   // `in` may alias buf_
    for (int i = 0; i < n_; i++) buf_[rev_[i]] = tmp_[i];
    for (int len = 2; len <= n_; len <<= 1) {
        int half = len >> 1, step = n_ / len;
        for (int i = 0; i < n_; i += len) {
            for (int j = 0; j < half; j++) {
                std::complex<float> w = tw_[j * step];
                if (inverse) w = std::conj(w);
                std::complex<float> u = buf_[i + j];
                std::complex<float> v = buf_[i + j + half] * w;
                buf_[i + j] = u + v;
                buf_[i + j + half] = u - v;
            }
        }
    }
    if (inverse) {
        float s = 1.0f / (float)n_;
        for (int i = 0; i < n_; i++) out[i] = buf_[i] * s;
    } else {
        std::memcpy(out, buf_.data(), sizeof(std::complex<float>) * n_);
    }
#endif
}

void FFT::rfft(const float* in, std::complex<float>* out) {
    for (int i = 0; i < n_; i++) buf_[i] = {in[i], 0.f};
    // Full complex FFT, keep the first n/2+1 bins.
    cfft(buf_.data(), full_.data(), false);
    std::memcpy(out, full_.data(), sizeof(std::complex<float>) * (size_t)bins());
}

void FFT::irfft(const std::complex<float>* in, float* out) {
    // Expand conjugate-symmetric spectrum, inverse FFT, take real part.
    buf_[0] = in[0];
    for (int k = 1; k < n_ / 2; k++) buf_[k] = in[k];
    buf_[n_ / 2] = in[n_ / 2];
    for (int k = n_ / 2 + 1; k < n_; k++) buf_[k] = std::conj(in[n_ - k]);
    cfft(buf_.data(), full_.data(), true);
    for (int i = 0; i < n_; i++) out[i] = full_[i].real();
}

} // namespace hushu::dsp
