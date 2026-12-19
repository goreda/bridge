// Portable SPSC PCM ring model with seek generations. Sequential model of
// accounting and fencing only: no threads, no audio device, no provider-quiescence claim.
// AdmissionCell is a LOCAL payload lifetime fence.
