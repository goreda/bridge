import Foundation

var passed = 0
var failed = 0
func check(_ name: String, _ condition: Bool) {
    if condition { passed += 1 } else { failed += 1; print("FAIL \(name)") }
}

let store = ObservationStore()

// 1: an unpublished property is unavailable, not zero.
check("unpublished sub-pos reads unavailable", store.subPosition() == .unavailable)

// 2-3: a published zero is a value and is not the same answer as unavailable.
store.publish(.subPos, .double(0))
check("a published zero reads as a value", store.subPosition() == .value(0))
check("a published zero is not unavailable", store.subPosition() != .unavailable)

// 4: a real position comes back as itself.
store.publish(.subPos, .double(37.5))
check("a published position reads back", store.subPosition() == .value(37.5))

// 5-7: a wrong-typed publish is refused by name, carried, never converted.
store.publish(.subPos, .int(50))
if case .notADouble(.int(let v)) = store.subPosition() {
    check("an int publish is refused and carried", v == 50)
} else { check("an int publish is refused and carried", false) }
store.publish(.subPos, .string("50"))
if case .notADouble(.string(let s)) = store.subPosition() {
    check("a string publish is refused and carried", s == "50")
} else { check("a string publish is refused and carried", false) }
store.publish(.subPos, .bool(false))
if case .notADouble(.bool) = store.subPosition() {
    check("a bool publish is refused, not read as zero", true)
} else { check("a bool publish is refused, not read as zero", false) }

// 8-9: the property is the mpv name and it is in the observable set.
check("the raw value is the mpv property name", ObservationProperty.subPos.rawValue == "sub-pos")
check("sub-pos is part of the observable property set",
      ObservationProperty.allCases.contains(.subPos))

// 10-11: an observer of sub-pos fires once per change and not on a re-publish.
let second = ObservationStore()
var seen: [Double] = []
let token = second.observe(.subPos) { change in
    if case .double(let v) = change.new { seen.append(v) }
}
second.publish(.subPos, .double(10))
second.publish(.subPos, .double(10))
second.publish(.subPos, .double(20))
check("the observer sees each change exactly once", seen == [10, 20])
token.cancel()
second.publish(.subPos, .double(30))
check("a cancelled observer hears nothing", seen == [10, 20])

if passed == 0 { print("ALL_CHECKS_FAILED n=0"); exit(1) }
print("ALL_CHECKS_PASS n=\(passed)")
if failed > 0 { exit(1) }
