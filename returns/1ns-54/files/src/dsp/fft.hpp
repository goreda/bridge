// Thin FFT layer. Two backends: Accelerate/vDSP on Apple (HUSHU_USE_VDSP),
// portable radix-2 elsewhere. Conventions follow numpy: rfft unscaled,
// irfft includes 1/n so a round trip is the identity.
#pragma once
#include <complex>
#include <vector>

namespace hushu::dsp {

class FFT {
public:
    explicit FFT(int n);   // n must be a power of two
    ~FFT();
    FFT(const FFT&) = delete;
    FFT& operator=(const FFT&) = delete;

    int size() const { return n_; }
    int bins() const { return n_ / 2 + 1; }

    void rfft(const float* in, std::complex<float>* out);            // n -> n/2+1
    void irfft(const std::complex<float>* in, float* out);           // n/2+1 -> n (1/n scaled)
    void cfft(const std::complex<float>* in, std::complex<float>* out, bool inverse);

private:
    int n_;
#if defined(HUSHU_USE_VDSP)
    struct VdspState;
    VdspState* vd_ = nullptr;
#else
    std::vector<int> rev_;
    std::vector<std::complex<float>> tw_;
#endif
    std::vector<std::complex<float>> buf_;
    std::vector<std::complex<float>> tmp_, full_;   // work buffers, preallocated in the ctor
};

} // namespace hushu::dsp
