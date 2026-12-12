// embedded-volume-tests/HarnessSink.swift
// Recording sink standing in for the host audio call's Bool acceptance in the embedded-volume harness.
// Uses: none
// Engine: gorav

/// Recording harness sink: stands in for the C3 host call's Bool
/// acceptance contract. Not production code.
final class HarnessSink {
    var calls: [Float] = []
    var accepts = true
    func apply(_ v: Float) -> Bool {
        if accepts { calls.append(v) }
        return accepts
    }
}
