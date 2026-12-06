import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter

// K5 seek proof: oracle-indexed landings. Fixture GOP=12 (keyframes 0,12,24,36),
// 25fps. BACKWARD seek lands on the keyframe <= target.
