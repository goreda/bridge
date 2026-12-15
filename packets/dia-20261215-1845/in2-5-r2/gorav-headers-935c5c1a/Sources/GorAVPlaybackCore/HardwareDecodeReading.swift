// G4 (arch-195l, dispatch L6) follow-up: `hwdec-current` is a fact, not an absence.
//
// mpv reports the active hardware decoder in `hwdec-current`, and the token `no` there means
// hardware decoding is OFF - a decision the player made, not a missing answer. Reading `no` as
// `.unavailable` would tell a caller "ask again later" about a question that has been answered,
// and reading it as a decoder named `no` would invent a decoder. Pure Swift, Linux-tested.

