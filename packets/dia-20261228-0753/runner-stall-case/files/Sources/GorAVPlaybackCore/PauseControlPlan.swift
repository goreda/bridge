import Foundation

/// PAUSE CONTROL at the host boundary. mpv answered "cycle pause" and
/// "set pause" from any state and never failed for it; the host then read the
/// pause property back. gorav's pump owns the actual pause, and the session's
/// setPaused is idempotent-but-throwing: it refuses when the audio sink cannot
/// quiesce. This is the decision in front of that call, so a host command gets a
/// typed answer instead of an error, and the answer names why nothing moved.

public enum PauseControlOp: Equatable, Sendable {
    case toggle
    case set(Bool)
}

/// Why a host pause command changed nothing.
public enum PauseControlIgnore: String, Equatable, Sendable {
    case alreadyPaused = "already-paused"
    case alreadyPlaying = "already-playing"
    case notStarted = "not-started"
    case shuttingDown = "shutting-down"
}

public enum PauseControlIntent: Equatable, Sendable {
    case pause
    case resume
    case ignored(PauseControlIgnore)
}

/// The facts half of an answer. unavailable is the pump's own
/// "no pause evidence yet" and is never turned into a zero; refused carries
/// the pump's typed refusal unchanged, because a refusal is an answer.
public enum PauseControlFacts: Equatable, Sendable {
    case unavailable
    case known(PauseFacts)
    case refused(PauseRefusal)
}

/// What the host gets back: what happened, plus the pump's own pause facts.
public enum PauseControlOutcome: Equatable, Sendable {
    case paused(PauseControlFacts)
    case resumed(PauseControlFacts)
    case ignored(PauseControlIgnore, PauseControlFacts)
    case refused(String)
}

/// The decision table. playing and paused are the plane's own states, not a
/// second flag kept beside it; shuttingDown covers closing and closed. A plane
/// that is neither playing nor paused cannot honor a pause request today, and
/// says so by name instead of silently dropping it.
public func decidePauseControl(op: PauseControlOp, playing: Bool, paused: Bool,
                               shuttingDown: Bool) -> PauseControlIntent {
    if shuttingDown { return .ignored(.shuttingDown) }
    switch op {
    case .toggle:
        if paused { return .resume }
        if playing { return .pause }
        return .ignored(.notStarted)
    case .set(let want):
        if want {
            if paused { return .ignored(.alreadyPaused) }
            if playing { return .pause }
            return .ignored(.notStarted)
        }
        if playing { return .ignored(.alreadyPlaying) }
        if paused { return .resume }
        return .ignored(.notStarted)
    }
}

/// The pump's reading as the facts half of an answer. The three shapes map one
/// to one: no evidence stays unavailable, a paused or playing reading carries
/// its facts, and a refusal is carried as a refusal.
public func pauseControlFacts(from reading: Result<PauseReading, PauseRefusal>) -> PauseControlFacts {
    switch reading {
    case .success(.unavailable): return .unavailable
    case .success(.paused(let facts)): return .known(facts)
    case .success(.playing(let facts)): return .known(facts)
    case .failure(let refusal): return .refused(refusal)
    }
}
