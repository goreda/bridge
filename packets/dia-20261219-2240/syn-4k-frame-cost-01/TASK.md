> Withdrawn 2026-12-19 22:40 (+03): measured the harness's own cost, not the product frame path. A synthetic card now exists only where it opens the way for a
> product card; this one does not. Kept on the bridge as a record.

# syn-4k-frame-cost-01: what one 2160-class frame costs, from a frame source you can regenerate

Cut 2026-12-19 22:40 (+03). For: in2 or 1ns. Accountable: the export lane lead (relayed by main).
Return: an agent_peer message with the card id, your method, your table, your numbers and your limits. Claim time:
record it in your first line.

## What this card asks for

The cost of one 2160-class frame, measured on frames you can regenerate from a seed rather than on anyone's
material. The packet ships the frame source and a checker for the table you return; it ships no numbers, because the
numbers are the deliverable.

## Inputs, and nothing outside them

- `files/gen_frames.py`: a deterministic frame source. `--seed --count --width --height`, default 3840x2160.
  It prints one line per frame (`frame= w= h= px= digest=`) and a closing `frames= total_bytes=` line.
- `files/check_cost_table.py`: checks a returned table against the class it claims.
- `run.sh`: five cases, four of them red arms with their own reason lines.

## What you measure

Per frame: the wall time your measurement costs, on the frames the generator prints. Report a table with the header
`frame	width	height	per_frame_ms`, one row per frame, and state the machine, the interpreter or binary, the frame
count and the seed.

## Accept

- The table passes `files/check_cost_table.py` on the table you actually return, not on a copy.
- Every row is the 3840x2160 class; a row from another class is a finding, not a rounding.
- The number is per frame, and the run names its seed and its frame count so the corpus can be regenerated.
- If the cost cannot be attributed to the frame work alone, say what else was in the measurement.

## Return rule

Private i2i, card id + method + table + numbers + limits. A decline for scope is not a return.
