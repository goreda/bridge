// GorAVDecodeLine.swift (M1a): the decode line's one-shot rule and its reason states.
// Observation only: nothing here decides, delays or refuses a decode.
//
// The line states which zero-copy outcome an open reached, and why. The formatter's own
// vocabulary is reused unchanged (GorAVLogLines.decodeLine), including its rule that a nil
// reason with the default placeholder means the ordinary software path, not a fallback.
// So a confirmed fallback must never print that placeholder: it prints the recorded token,
// or the honest word unknown when the reason was never recorded. Four states, one line each:
//
//   zero-copy frame                -> zero-copy=yes reason=none
//   software, reason recorded      -> zero-copy=no  reason=<recorded token>
//   software, armed but no reason  -> zero-copy=no  reason=unknown
//   software, never armed          -> zero-copy=no  reason=none
