import Foundation
import GorAVCore

// Acceptance for in2-229: a lifecycle mark answers what it did.
// Base arm: this file does not compile against the base DecoderInventory.swift, because
// MarkOutcome does not exist there - the red arm is by construction, not by a count.

var pass = 0
var fail = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok {
        pass += 1
        print("PASS \(name)")
    } else {
        fail += 1
        print("FAIL \(name) \(detail())")
    }
}

var inv = DecoderInventory()
let a = DecoderIdentity(session: 7, handle: 1)
let b = DecoderIdentity(session: 8, handle: 1)

check("register a", inv.register(a, kind: .videoSoftware, codec: "h264") == .registered)
check("mark applies and names the previous lifecycle",
      inv.mark(a, .closed) == .applied(previous: .open))
check("the lifecycle is closed after the mark", inv.snapshot(a)?.lifecycle == .closed)
check("a second mark names the lifecycle it replaced",
      inv.mark(a, .draining) == .applied(previous: .closed))

let unknown = DecoderIdentity(session: 7, handle: 99)
check("a mark on an identity this inventory does not hold is named",
      inv.mark(unknown, .closed) == .unknownIdentity)

check("register b", inv.register(b, kind: .audioSoftware, codec: "aac") == .registered)
inv.invalidateSession(7)
check("a mark on an invalidated session is named",
      inv.mark(a, .closed) == .invalidatedSession)
check("a snapshot for an invalidated session is gone", inv.snapshot(a) == nil)
check("another session's mark still applies",
      inv.mark(b, .failed) == .applied(previous: .open))

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
