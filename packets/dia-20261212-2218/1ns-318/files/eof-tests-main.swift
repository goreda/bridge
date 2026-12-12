import Foundation

var checks = 0
var failures = 0
func check(_ c: Bool, _ m: String) {
    checks += 1
    if !c { failures += 1; FileHandle.standardError.write(Data("FAIL \(m)\n".utf8)) }
}

let store = ObservationStore()
check(store.eofReached() == .unavailable, "an unpublished eof-reached is unavailable, not false")
store.publish(.eofReached, .bool(false))
check(store.eofReached() == .value(false), "false is a value")
check(store.eofReached() != .unavailable, "false is not the same answer as unavailable")
store.publish(.eofReached, .bool(true))
check(store.eofReached() == .value(true), "true reads as value(true)")
store.publish(.eofReached, .double(1))
check(store.eofReached() == .notABool(.double(1)), "a non-bool is refused by name, not collapsed to .none")
check(store.boolReading(.idleActive) == .unavailable, "the same rule on idle-active, unpublished")
store.publish(.idleActive, .bool(true))
check(store.boolReading(.idleActive) == .value(true), "idle-active true reads as a value")
var notes = 0
let tok = store.observe(.eofReached) { _ in notes += 1 }
store.publish(.eofReached, .bool(false))
check(notes == 1, "a change notifies its observer once")
store.publish(.eofReached, .bool(false))
check(notes == 1, "an unchanged publish notifies nobody")
tok.cancel()
check(store.observerCount == 0, "cancel removes the observer")
print(failures == 0 ? "ALL_CHECKS_PASS n=\(checks)" : "FAILURES=\(failures)")
exit(failures == 0 ? 0 : 1)
