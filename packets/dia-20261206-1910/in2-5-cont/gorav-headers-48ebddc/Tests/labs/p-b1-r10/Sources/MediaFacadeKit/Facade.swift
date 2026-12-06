import Foundation

/// The facade: maps public media commands/properties/observers onto a pluggable
/// MediaEngine (P-B1). Pure forwarding plus validation against the installed approved
/// E1 row table (facade-rows.tsv). Gating, from the approved rows only:
/// - command: a `command` row; arguments bind positionally in the row's declared
///   order (required specs first in order, optionals may be appended in order) and
///   each supplied argument is type-checked against its spec. Command results pass
///   through unchecked ("command-result-or-error": any result value, errors thrown).
/// - get: a `property-get` or `property-mutate` row.
/// - set: a `property-set` or `property-mutate` row (the property-set row governs
///   when both exist); the value is bound against the row's single typed "value:"
///   argument spec, whose token carries the posted domain: "number(0.01..100)"
///   enforces the explicit bounds, "number(percent)" enforces the numeric type only
///   (percent is a unit annotation - no 0..100 range is invented), and
///   "integer|string(auto|no)" enforces finite integral numbers or the exact enum
///   strings. The value_type column is the property's looser result type
///   ("-or-unavailable" admits .none), kept for get/observe shape reference.
/// - observe: a `property-observe` row only.
/// - unobserve: no row gate.
