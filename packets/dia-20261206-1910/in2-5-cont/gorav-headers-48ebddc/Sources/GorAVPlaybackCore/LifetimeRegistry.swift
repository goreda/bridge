// PROCESS-OWNED LIFETIME REGISTRY (r3-rev1, peer interim review S1 findings
// 1-4, 2026-10-25). Capability state machine:
//   * reserve(kind:) -> one-shot Reservation token. Consumed exactly once
//     by register(token:) (commit) or rollback(token:) (release); a token
//     that DEINITS unconsumed rolls itself back (finding 4: dropped
//     tokens must not leak).
//   * TERMINAL OBLIGATIONS ARE RESERVED, not headroom-checked (finding
//     1): reserve(.active) atomically claims active + a pendingTerminal
//     unit. Public reserve(.fault/.tombstone) must fit UNDER the pending
//     obligation (faults + pending < cap), so the later active->terminal
//     reclassify ALWAYS commits - it consumes the pending unit, it never
//     needs fresh headroom and can never fail mid-teardown.
//   * Registration is an UNFORGEABLE CAPABILITY (finding 2): register()
//     returns a RegistrationToken object; reclassify/rebind/reclaim
//     require THAT object (identity match), not a guessable UInt64.
//     Valid transitions are active->{fault,tombstone} ONLY; terminal
//     kinds are immutable afterwards (no terminal->active, no
//     terminal->terminal).
//   * The registry entry keeps an IMMUTABLE CONTEXT ROOT (finding 3):
//     the object bound at register() is never replaceable, so a late
//     provider refCon can never be freed by a rebind.
//     attachFaultGraph() ATTACHES a separate typed FaultPayloadGraph
//     alongside the root (the old rebind API is deleted).
//   * Registration-id wrap is TYPED (finding 4): when the id minter
//     would wrap, the registry flips to permanently exhausted (typed
//     refusals), never an id reuse.
//   * reclaim() still requires a ProviderReleaseProof that NOTHING can
//     construct today (internal init) - honestly unreachable; this is
//     access-narrowing, NOT a provider-release proof implementation
//     (finding 2 caveat carried, not claimed closed).
//   * No AtomicU64()! trap: cell-creation failure -> unavailable, all
//     reserves fail typed.
// POLICY VALUES (lane-0 REVIEW PROPOSAL, UNRATIFIED test-policy
// candidates only - NOT accepted production limits, NOT provider-
// derived): maxActiveSessions = 1, maxRetainedFaults = 4,
// maxRetainedTombstones = 4.
import Foundation

