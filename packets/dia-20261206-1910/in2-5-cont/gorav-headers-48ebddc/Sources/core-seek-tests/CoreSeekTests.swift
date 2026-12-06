import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVPlaybackCore

// S5 core-contract adversarial coverage (FAKE provider seam). This suite proves CORE behavior
// (ACK-only-on-nativeReady, typed refusals, no-wrap mints) - it does NOT close the REAL
// held-native cancel/close/interrupt, actual partial-mutation injection, native-queue race, or
// real multi-pull drain gaps; those need the actual decoder path (separate evidence).

