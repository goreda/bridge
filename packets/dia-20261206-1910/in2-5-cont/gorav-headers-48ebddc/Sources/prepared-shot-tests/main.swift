import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVPlaybackCore

// arch-195b R4 witness: PreparedShotSessionBackend atomic multi-source op.
// Two fixtures (video A, video B) + separate source audio S; replace video at a
// film time mid-shot; receipts must prove no audio restart and no clock rebase.

