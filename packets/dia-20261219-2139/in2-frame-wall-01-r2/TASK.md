# in2-frame-wall-01-r2: 404.0 ms of wall per frame, measured over a whole run

Cut 2026-12-19 21:39 (+03). Accountable: the export loop lead (lane lead, relayed by main). Return: an agent_peer message in the
i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The only wall measurement on record is 471.86 seconds over 1,168 frames, 404.0 ms per frame against a budget of
120, and this card asks for the change that brings a whole run's wall under the budget with a real wall record in
the rig, not a sum of stage times standing in for it.

## This card replaces a withdrawn one, and why

`in2-frame-wall-01` was placed with a session id in its text. The id is gone here: the run is named as the run
recorded in in2's H-1024 return in this channel, and only its two numbers travel.

## Where the numbers come from

From in2's own H-1024 return: `471.86` seconds over `1,168` frames, which is `404.0` ms per frame. That return also
settled the point this card is built on: `99.8` ms is `frame-step` plus `encode`, and it does not stand in for
wall, because render, readback and queue sit between them. So the rig's `export.frame.wall_ms` surface has no
record today and reads GAP, which is never green.

## What to deliver

1. A rig scenario `export.frame.wall_ms` in `rig/scenarios/export.json` with `"expect": {"max": 120}`, reading a
   real wall record from a run (seconds and frames), not from a sum of stage times.
2. The change in the export loop that brings a whole run's wall to at most 120 ms per frame, with the file, the
   call site and the caller that reaches it.
3. The same run re-measured: seconds, frames and the resulting ms per frame, with `frame-step`, `render`,
   `readback` and `encode` beside it.

## Acceptance

- A whole-run wall record exists and reads at or under 120 ms per frame; the new scenario is GREEN where the
  surface is GAP today.
- `frame-step` plus `encode` is never offered as the wall figure; if the wall is measured by a timer around the
  run, say where that timer starts and stops.
- The change is in the product tree, with a caller.
- No real line, media name, home path or session id in the return: numbers only.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the scenario entry, the changed file and
call site, and the re-measured run's seconds and frames. A decline for scope is not a return.
