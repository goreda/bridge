// The stub the witness compiles against: the four legs of PhotonExportFrameIdentity this file's query region uses.
public struct PhotonExportFrameIdentity: Equatable, Sendable {
    public let sessionID: String
    public let sessionGeneration: UInt64
    public let sequence: UInt64
    public let surfaceRevision: UInt64
    public init(sessionID: String, sessionGeneration: UInt64, sequence: UInt64, surfaceRevision: UInt64) {
        self.sessionID = sessionID; self.sessionGeneration = sessionGeneration
        self.sequence = sequence; self.surfaceRevision = surfaceRevision
    }
}
