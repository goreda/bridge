// PROPOSED adapter delta (binding r3), 2026-10-16, ZDYM provider/build lane.
// NOT_RUN: not compiled, not imported, not reviewed, not part of assembly r8.
// Architect ruling 03:46 + r2 REVISE 03:48: smallest safe route = consume the
// pinned fixture from an independently hashed, immutable, owned byte snapshot
// through custom read/seek callbacks. No URL/path reopen anywhere on this route.
