// case: objc-override-wrong — the mutation control for the platform class: the same shape, but the
// name is declared by no superclass anywhere in our stubs, so a Mac build rejects it too. It must stay
// a PRODUCT error and turn the gate red.
import AppKit

final class WrongOverrideProbe: NSView {}

extension WrongOverrideProbe {
    override func notAMemberOfAnySuperclass() {}
}
