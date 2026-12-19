> Withdrawn 2026-12-19 22:40 (+03): no product line pinned; its acceptance was the lab's own control. A synthetic card now exists only where it opens the way for a
> product card; this one does not. Kept on the bridge as a record.

# syn-grain-bar-detector-01: the bar is found, the picture is kept

Cut 2026-12-19 22:40 (+03). For: in2 or 1ns. Accountable: the grain lane lead (relayed by main).
Return: an agent_peer message with the card id, your method, your table, your numbers and your limits. Claim time:
record it in your first line.

## What this card asks for

Whether a region pass finds the letterbox bars and leaves the picture alone. The packet ships a frame description
with bars and a picture rectangle, and a checker that refuses a table which found no bar, overlapped the picture, or
shrank it to a sliver.

## Inputs, and nothing outside them

- `files/gen_bars.py`: a synthetic frame description, `--seed --count --width --height --bar`. Default 720x480 with
  60-pixel bars top and bottom, described as JSON, no media bytes.
- `files/check_regions.py`: checks a returned region table.
- `run.sh`: six cases, three of them red arms.

## What you measure

The regions your pass finds, per frame, in the table shape `frame	kind	y0	y1	x0	x1` with kind `bar` or `picture`.

## Accept

- The table passes `files/check_regions.py` as returned.
- Every frame has at least one bar and exactly the picture rectangle the description gives.
- Grain eligibility is stated for the picture region only, and the bar is excluded by name, not by a count.
- A run where the bar size changes still finds the bar: a detector that only works at one bar height is a finding.

## Return rule

Private i2i, card id + method + table + numbers + limits. A decline for scope is not a return.
