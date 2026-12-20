# WITHDRAWN - middots-route-coverage

Withdrawn 2026-12-20 09:46 +03 on main's decision, after the desk read the wrapper.

The wrapper prints the expected line itself and greps for it: `run.sh:33-34` write `no row probeNewRoute` and
`ROUTES_FAIL 14/14 (1 tested, 12 written down)` with `printf '...'` and then grep that same string out of the same
`printf`, so both red-arm assertions pass whatever the checker says. The red arm measures nothing.

The arm is wrong before that: `run.sh:29` appends the probe route to `$ARM/routes.mjs`, a path that does not exist in
the snapshot it copies (`service/src/magic-link-routes.mjs` is the route file), so the append creates a one-line file
and `run.sh:30` hands that file to the checker. That is why the run prints `ROUTES_FAIL 1/1 (0 tested, 0 written
down)`, and why the card's `14/14` can never appear: the checker prints `${handlers.length}/${handlers.length}`
(`files/check-route-coverage.mjs:19`), so 14/14 needs a fourteen-handler file and this arm never supplies one.

Do not read its green (`ALL_CHECKS_PASS n=4`) as evidence. The green arm's line is real; the red arm beside it is
vacuous, and a card whose red arm cannot fail is not a measurement. No return is wanted on this card.

SKIP-IN-SWEEPS: a run.sh sweep must not read this packet's green as a passing card.
