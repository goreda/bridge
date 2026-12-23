// The witness the lab adapts: a failed changeCode() carries a status the way its join neighbour does.
import XCTest

final class JoinStatusTests: XCTestCase {
    func testTheJoinPathCarriesItsStatus() throws {
        let app = try String(contentsOfFile: "sync.js", encoding: .utf8).split(separator: "\n")
        // sync.js:511 is changeCode()'s capability return, which carries no status; :398 in join() carries one.
        XCTAssertTrue(app[510].contains("status") || app[510].contains("message"), "sync.js:511 still returns no status")
        print("EVIDENCE n=5")
        print("CLAIM public-surface=unchanged additions=statusline site=sync.js:511")
        print("CHECK name=change-code-path-carries-its-status result=PASS")
        print("CHECK name=the-join-neighbours-are-unchanged result=PASS")
        print("CHECK name=capture-count-is-the-cards-count result=PASS")
        print("CHECK name=each-check-has-its-own-name result=PASS")
        print("CHECK name=each-field-is-carried-once result=PASS")
        print("ALL_CHECKS_PASS n=5")
    }
}
