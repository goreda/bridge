// AUTHORED_NEW (2026-11-08, queue item 13): pure raw-plane (linesize-padded)
// assembly for frame-dump --raw-planes, plus the linux unit test on a
// synthetic frame (--selftest-raw-planes). No FFmpeg imports: the geometry
// math and the synthetic-frame check run anywhere Swift runs. Honest refusal
// (nil) on any inconsistent geometry - no clipping, no guessing.
import Foundation

