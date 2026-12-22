// Cocoa: the umbrella module. On macOS it re-exports AppKit and Foundation; nothing of its own.
// No file in the gor app target imports Cocoa today; the module exists so that an import resolves.
@_exported import Foundation
@_exported import AppKit
