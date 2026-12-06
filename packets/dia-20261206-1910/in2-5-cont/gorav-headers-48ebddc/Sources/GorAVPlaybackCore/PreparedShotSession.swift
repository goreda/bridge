import Foundation
import GorAVCore
import GorAVNativeProbeKit

// Sources/GorAVPlaybackCore/PreparedShotSession.swift
// arch-195b R4: atomic multi-source prepared-shot session.
// Pure coordinator state logic only. This does not open or swap media, start audio,
// or bind a real film clock. Receipts here describe coordinator bookkeeping,
// not observed playback commits. A concrete session adapter is still required.

