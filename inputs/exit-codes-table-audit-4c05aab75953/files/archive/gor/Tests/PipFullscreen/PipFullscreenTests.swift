// PipFullscreenTests: the pip entry plan, and the wiring that reads it.
//
// The owner reported twice that pip is window-only (2026-12-11 02:38: "pip haala
// window only. fullscreen iken calismiyor kisayol. menu item de greyed out"). The
// cause was not the action: the menu validation refused the item whenever
// playerFullscreenState was true, and the shortcut is that item's key equivalent, so
// the same refusal killed the key. The action had already learned to leave fullscreen
// and enter pip once geometry settled; the menu was the second opinion, and wrong.
//
// The plan is extracted from Sources/gor/App/AppDelegate-Menu.swift by
// extract-plan.py, so this runs against the shipped decision. The AppKit wiring itself
// cannot run on Linux; run.py pins it by reading the source, and says so.
import Foundation
#if canImport(Glibc)
import Glibc
#endif

func runAll() -> Int {
    var failures = 0
    func check(_ ok: Bool, _ what: String) {
        if ok { print("ok   \(what)") } else { failures += 1; print("FAIL \(what)") }
    }

    // The state table. Every row is a state the owner can be in.
    let table: [(window: Bool, fullscreen: Bool, transition: Bool, plan: PipEntryPlan, menu: Bool)] = [
        (false, false, false, .refusedNoWindow, false),
        (false, true, false, .refusedNoWindow, false),
        (true, false, false, .proceed, true),
        (true, true, false, .deferred, true),      // the regression: fullscreen, steady
        (true, false, true, .deferred, true),      // mid geometry transition
        (true, true, true, .deferred, true),
    ]
    for row in table {
        let plan = PipEntryPlan.plan(hasWindow: row.window, fullscreen: row.fullscreen, transitionActive: row.transition)
        let label = "window=\(row.window) fullscreen=\(row.fullscreen) transition=\(row.transition)"
        check(plan == row.plan, "\(label) -> \(plan) (want \(row.plan))")
        check(plan.menuAvailable == row.menu, "\(label) menuAvailable=\(plan.menuAvailable) (want \(row.menu))")
    }

    // The property the fix exists for: fullscreen must never disable the item, because
    // leaving fullscreen is step one of the entry, not a reason to refuse it.
    for transition in [false, true] {
        check(PipEntryPlan.plan(hasWindow: true, fullscreen: true, transitionActive: transition).menuAvailable,
              "fullscreen never disables the pip item (transition=\(transition))")
    }
    // And the one state that does: no window to shrink.
    check(PipEntryPlan.plan(hasWindow: false, fullscreen: false, transitionActive: false).menuAvailable == false,
          "no overlay window disables the pip item")

    print(failures == 0 ? "PASS PipFullscreen checks" : "FAIL PipFullscreen checks failures=\(failures)")
    return failures
}

@main
struct PipFullscreenTests {
    static func main() {
        if runAll() != 0 { exit(1) }
    }
}
