import Foundation

// Source session binding moved out of PlaybackCore.swift (G-040b45).
// No behavior change.
// Layer: L0

/// r3 S6: SOURCE SESSION BINDING. Identity is (session, revision): the
/// owner-issued session id (S7 wiring point) plus the presentation
/// revision (a seek bumps the revision, never the session). Events from
/// any other binding are STALE - a typed violation, never silently
/// played.
public struct SourceSession: Sendable, Equatable, Hashable {
    public let session: UInt64
    public let revision: UInt64
    public init(session: UInt64, revision: UInt64) {
        self.session = session; self.revision = revision
    }
}

