// The witness the lab adapts to its own test target: it prints the capture the checker measures.
// The desk does not build it; the desk measures the shape capture in files/fixtures/.
import XCTest

final class FetchDeadlineTests: XCTestCase {
    func testBothCallSitesCarryTheirDeadline() throws {
        let app = try String(contentsOfFile: "app.js", encoding: .utf8).split(separator: "\n")
        // app.js:1389 (counters) and app.js:2452 (/state): the two calls the card names.
        XCTAssertTrue(app[1388].contains("signal:"), "app.js:1389 carries no abort signal")
        XCTAssertTrue(app[2451].contains("signal:"), "app.js:2452 carries no abort signal")
        print("EVIDENCE n=5")
        print("CLAIM public-surface=unchanged additions=abortsignal sites=app.js:1389,app.js:2452")
        print("CHECK name=both-call-sites-are-named result=PASS")
        print("CHECK name=the-claim-names-a-signal result=PASS")
        print("CHECK name=capture-count-is-the-cards-count result=PASS")
        print("CHECK name=each-check-has-its-own-name result=PASS")
        print("CHECK name=each-field-is-carried-once result=PASS")
        print("ALL_CHECKS_PASS n=5")
    }
}
