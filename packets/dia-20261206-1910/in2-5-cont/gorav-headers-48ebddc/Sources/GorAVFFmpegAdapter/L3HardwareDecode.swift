// AUTHORED NEW (2026-10-25, L3 formats/hardware-decode lane).
// VideoToolbox hardware-decode session with MEASURED software fallback.
// Every state transition is recorded in the receipt; nothing is inferred from
// the configure line. Off-Darwin builds attach nothing (shim returns -2) and
// the receipt says so.
import Foundation
import CFFmpeg
import GorAVCore

