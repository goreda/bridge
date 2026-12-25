import AppKit

// Fixture B: the same shape of diagnostic, and nothing to inherit - the receiver is a root class the
// tree declares, so the missing member is the tree's own and the diagnostic stays a product error.
final class ProbeRoot {
    func probe(_ r: ProbeRoot) -> Bool { r.window != nil }
}
