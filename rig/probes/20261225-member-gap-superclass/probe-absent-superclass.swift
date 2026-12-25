import AppKit

// Fixture A: the receiver is declared in the tree and inherits from a class this stub set does not
// declare (NSWindowController). The member it cannot see is inherited, so the diagnostic is the
// instrument's gap, not a product defect.
final class ProbeHost: NSWindowController {
    func probe(_ h: ProbeHost) -> Bool { h.window != nil }
}
