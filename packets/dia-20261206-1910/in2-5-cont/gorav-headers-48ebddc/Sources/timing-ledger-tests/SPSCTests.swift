// L1 rework SPSC tests (architect PART1 findings 1/2/4): frame alignment,
// event-time stamps, overflow latch, direct-buffer render, and a real
// two-thread conservation smoke (producer/consumer concurrently).
import Foundation
import GorAVPlaybackCore

