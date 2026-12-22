// case: objc-override-platform — AppKit declares NSView.layout() as an @objc method, so a Mac build
// accepts this override written in an extension. Linux has no Objective-C runtime, so the frontend
// refuses it; the gate must report it as PLATFORM, naming the stub member NSView.layout.
import AppKit

final class PlatformOverrideProbe: NSView {}

extension PlatformOverrideProbe {
    override func layout() {}
}
