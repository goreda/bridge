# implement-admin-probe-read-has-its-own-deadline

The admin probe fetch at `app.js:1358` passes only its caller's signal and has no deadline of its own, so it can wait on
a stalled peer as long as the caller does not abort. This card gives it a scoped deadline of its own; the caller's abort
still wins.

On 4bbfd36d the two reads at `:1409` and `:2491` are inside `withScopedReadDeadline`; `:1358` is not. Those two are out of
scope because this card does not own them, not because they lack a deadline.
