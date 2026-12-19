// hdr-score - L5 readback scoring CLI r5 (block 78d L5/M3).
// r5: TWO sidecars (gorav + reference each carry their OWN envelope); the
// scorer cross-checks corpus frame identity between them; margins arrive as
// an envelope (status + sha256 + values); frame hashes use the in-lane
// pure-Swift SHA-256 (no platform fallback that could PASS unhashed).
// Exit: 0 = PASS, 1 = FAIL, 2 = usage/data error.
