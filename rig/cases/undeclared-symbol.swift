// undeclared-symbol.swift — a shipped file that calls a name nothing declares.
// or not a stub module is in play. A stub can only be blamed for a name the file imports from a
// framework; a name the file's own target should declare is the tree's own defect.

import AppKit
import Foundation

final class SidebarRepro {
    var views: [NSView] = []

    func installChrome() {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        views.append(container)
    }

    func refreshChrome(_ rows: [NSView]) {
        for view in views {
            view.needsDisplay = true
        }
        views.append(contentsOf: rows)
    }
}

final class SidebarSmoothingRepro {
    var views: [NSView] = []

    func prepare() {
        let container = NSView()
        container.wantsLayer = true
        views.append(container)
    }

    func apply() {
        for view in views {
            view.needsLayout = true
        }
    }

    func settle() {
        // The target is supposed to declare this helper; nothing in the file does.
        applySmoothToSubviews()
    }
}
