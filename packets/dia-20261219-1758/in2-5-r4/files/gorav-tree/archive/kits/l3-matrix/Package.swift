// swift-tools-version:5.9
// Standalone portable build of the golden matrix checker (reference lane).
// In the product repo (goreda/gorav @ ohal/gorav), the integrator instead
// wires this same Sources/l3-convert-matrix-tests directory as a target of
// the ROOT package with the GorAVFFmpegAdapter dependency and the
// L3_PROVIDER swift define, so `swift run l3-convert-matrix-tests` also
// replays the matrix against the real pinned L3SampleConverter.
// See README.md for the exact snippet.
