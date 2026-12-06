import Foundation

// W-gdb-027 transport truthfulness vectors, Swift side.
// NOT_RUN: authored without a Swift toolchain, against the pinned excerpt only
// (product repo private). This file does NOT import GorAVFFmpegAdapter, so it
// models capture() over raw AVIO observations. Integration step for the owner:
// replace `Candidate.reference` with a call that builds an AVIOContext fixture
// and calls ActiveTransportSnapshot.capture (needs @testable import).

