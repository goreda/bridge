# in2-export-speed-scenarios-01: the export speed budgets as rig scenarios, and the rows that decide them

Owner: in2tinct. Return: `returns/in2-export-speed-scenarios-01/` on `goreda/bridge`. Claim time: the lab records
it in its first line.

This card replaces `in2-diag-corpus-parser-01`, which is withdrawn: the rig landed with `rig/lib/diag_parse.py`,
which already does that parsing, and the desk does not ask a lab to write the same parser twice.

## What this card is

The rig holds behaviour scenarios in its own format (`rig/scenarios/export.json`, `rig/SCHEMA.md`). This card adds
the export **speed** budgets to that set as four scenarios, and proves that each one is decided by the row it names:
two that today's fixture is already outside, and two it is inside, so the set discriminates rather than being red by
construction.

## The four scenarios

`files/scenarios/export-speed.json`, in the rig's own shape (`id`, `surface`, `per_session`, `expect.max`, `why`):

| scenario | surface | max | what the fixture line gives | verdict |
| --- | --- | ---: | --- | --- |
| `export.frame.wall_ms` | `export.frame.wall_ms` | 120 | frame-step 50.8 + encode 49.0 = 99.8 | GREEN |
| `export.encode.libavcodec` | `export.encode.libavcodec` | 60 | encode 49.0 | GREEN |
| `export.render.readback` | `export.render.readback` | 2 | readback 16.6 | RED |
| `export.convert.sws` | `export.convert.sws` | 5 | sws 9.1 | RED |

The fixture lines are the rig's own (`rig/tests/fixtures/sample/gor_diag.log`, render-cost and encoder-cost stages,
values masked as the rig masks them). `files/check.py` reads the four numbers out of those lines rather than being
told them, so a fixture that moves moves the verdict.

## The corpus figures, and whose they are

The owner's recorded corpus is not in this packet and not on the bridge: `rig/corpus/` is gitignored. The figures
quoted in the `why` fields (404 ms/frame for the wall, 264.5 for libavcodec, 16.1 for readback, 9.9 for sws) are the
owner's measurements relayed to the desk, not the desk's own readings, and the card does not restate them as
measured here. What the packet proves is the scenario set and the arithmetic on the fixture lines it carries.

## Accept

- The four scenarios are in the rig's own format and load through the rig's own path, not a new format of their own.
- Each verdict comes from its own row: the two the fixture exceeds are RED, the two it stays inside are GREEN.
- Loosening one scenario's max flips that scenario and no other. `files/check.py` plus `sh run.sh` prove both arms
  on the packet's bytes: `SELFTEST_OK checks=4 cases=3`.
- No accepted value is invented. Every number in a verdict row is read from a line in this packet, and every number
  attributed to the corpus says whose measurement it is.

## Done means

Executed on this packet's bytes: the four rows as printed, the two arms, and the scenario file's own diff against
`rig/scenarios/export.json` so a reader can see exactly which scenarios are new. Label every claim EXECUTED or
NOT_RUN. If the rig's runner reports GAP for a surface rather than a verdict, say which surface and why.

## Out of scope

No product source, no product edits, no network, and no change to the rig's boundary sentence: the simulator speaks
from recorded observations, it is not Apple's behaviour.
