# implement-admin-probe-read-has-its-own-deadline

The admin probe fetch at `app.js:1358` passes only its caller's signal and has no deadline of its own, so it can wait on
a stalled peer as long as the caller does not abort. This card gives it a scoped deadline of its own; the caller's abort
still wins.

The two reads at `:1409` and `:2491` are out of scope: at 4bbfd36d none of the three is wrapped, and those two get their
deadline from the 0345 card, which has not landed.
