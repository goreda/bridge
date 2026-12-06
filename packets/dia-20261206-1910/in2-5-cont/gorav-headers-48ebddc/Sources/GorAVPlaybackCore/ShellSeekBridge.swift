// ShellSeekBridge (S5 shell integration): the shell-facing seek entry point.
// Owns ONE CoreSeekDriver per provider open and maps the contract outcome to the
// shell's barrier/revision semantics. The bridge NEVER attests a flush the receipt
// does not evidence: a committed seek attests .flushed ONLY when the nativeReady
// facts are complete (flushObserved + packetFeedReset + decoderReset +
// packetAccountingReconciled). Anything mutated-but-not-ready, or any nativeReady
// with incomplete facts (provider attested ready but the barrier is not
// attestable from the receipt), fails closed as requiresClose.
import Foundation
import GorAVNativeProbeKit

