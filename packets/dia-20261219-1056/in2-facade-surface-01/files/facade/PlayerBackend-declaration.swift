// Declaration surface carried from the product tree, for a decision ledger.
// Source: Sources/gor/Engine/MPVCommand.swift, lines 195-202, at gor revision a8153e1a6654b3c6143a6669b77055cef88b3b69.
// Only declarations are carried: the conforming structs' bodies stay off this bridge.

enum PlayerBackendAdmission: Equatable {
    case ready
    case unavailable(String)
}
protocol PlayerBackend {
    var engine: PlayerEngine { get }
    func admission() -> PlayerBackendAdmission
}
