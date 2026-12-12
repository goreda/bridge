// selection-owner-tests/Gate.swift
// Actor gate: wait() suspends callers until release() resumes all waiters, used to hold a selection request open in the owner tests.
// Uses: none
// Engine: gorav

actor Gate {
    private var open = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    func wait() async { if open { return }; await withCheckedContinuation { waiters.append($0) } }
    func release() { open = true; for w in waiters { w.resume() }; waiters = [] }
}
