# in2-seam-toggle-01 - the PlayerBackend seam as a decision model

Product-development material under the owner's grant, Python only: runnable on the lab's side and on
ours, no Swift, no product source in the packet.

Grounded in the seam's own ADR (`docs/adr/0002-player-backend.md`, carried here for the two
sentences the model rests on): "New playback work uses PlayerBackend after e1; route stays mpv until
p-switch", "Unsupported commands refuse explicitly", "no parallel backend path".

`model.decide(request)` answers one request - which backend serves it, or that it refuses - and
returns a reason code with every answer: `PRE_E1_MPV`, `NEW_WORK_BACKEND`,
`EXISTING_MPV_UNTIL_PSWITCH`, `PSWITCH_ALL_BACKEND`, `UNSUPPORTED_REFUSES`, `PSWITCH_WITHOUT_E1`,
`NO_PARALLEL_PATH`, `WORK_CLASS_UNKNOWN`, `BACKEND_UNKNOWN`, `NOT_A_REQUEST`.

    sh run.sh        # -> ALL_CHECKS_PASS n=16

The corpus has twelve named cases, one per rule, and three checks over the model's whole reachable
space (every combination of e1, p-switch, work class and support): every state answers with a
declared code, no state reaches PlayerBackend before e1, and no state answers with anything but a
backend or an explicit refusal.

Red arm, measured before the cut: move one boundary (route existing work to PlayerBackend before
p-switch) and the run prints `CHECKS_FAILED n=1` naming that case.

Limits: this is a model of the decision the ADR states, not the shipped code. It does not test the
seam's implementation, does not read Swift, and a green run is not evidence that the migration is
behaviour-neutral or that any command is supported. No acceptance claim.
