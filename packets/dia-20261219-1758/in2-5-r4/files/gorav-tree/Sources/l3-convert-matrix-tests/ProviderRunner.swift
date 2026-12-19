// Provider lane: replays the golden matrix against the REAL pinned
// L3SampleConverter (Sources/GorAVFFmpegAdapter/L3SampleConvert.swift,
// product pin 2112af0d, branch ohal/gorav) through the gorav_l3_swr_* shim.
// This whole file compiles to nothing unless the product package defines
// L3_PROVIDER for this target and links GorAVFFmpegAdapter (see README.md).
