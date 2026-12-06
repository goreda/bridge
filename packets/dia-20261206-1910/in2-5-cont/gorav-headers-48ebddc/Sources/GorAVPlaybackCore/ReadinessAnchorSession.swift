import Foundation

/// 189k PERMANENT ENGINE RULE (owner block 189k, 2026-11-07 01:50 +03):
/// the audio clock starts only after frame 0 is decoded AND presented;
/// after every seek: flush the queue, present the first frame, then
/// restart the clock. Frame 0 of each generation is the readiness anchor
/// and never receives a scheduler decision. maxLate and all downstream
/// asserts are unchanged by this type; it owns ONLY the ordering state so
/// no harness or shell can reimplement (or skip) the rule.
///
/// The session is deliberately small and platform-neutral (Linux-testable):
/// callers perform the real decode/present/clock work and move the session
/// through its typed gates. A clock start requested before the anchor is
/// presented is REFUSED (typed), never silently permitted.
