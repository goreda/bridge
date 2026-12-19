> Withdrawn 2026-12-19 22:40 (+03): no product line pinned; a sigma measurement with nothing on the product side to answer. A synthetic card now exists only where it opens the way for a
> product card; this one does not. Kept on the bridge as a record.

# syn-grain-proxy-calib-01: sigma by luma bin, on a grain proxy you can regenerate

Cut 2026-12-19 22:40 (+03). For: in2 or 1ns. Accountable: the grain lane lead (relayed by main).
Return: an agent_peer message with the card id, your method, your table, your numbers and your limits. Claim time:
record it in your first line.

## What this card asks for

A grain proxy's strength, bin by bin, on frames generated from a seed. The packet ships the generator and a checker
for the table; the sigma values are the deliverable.

## Inputs, and nothing outside them

- `files/gen_grain.py`: synthetic frames with a grain amount, `--seed --width --height --amount --count`. Default
  720x480, amount 40. The same seed and amount reproduce the same digests; a different amount changes them.
- `files/check_sigma_table.py`: checks a returned table for bin coverage, for samples, and for a basis column.
- `run.sh`: six cases, four of them red arms.

## What you measure

Sigma per luma bin on the generated frames, and the shift column for your identity control. Report a table with the
header `bin	luma_lo	luma_hi	sigma	samples	shift`.

## Accept

- The table passes `files/check_sigma_table.py` as returned.
- Bins are contiguous and each carries its sample count; a bin with no samples is a finding, not a zero.
- The identity control is shown: shift 0 gives the reference sigma, and a nonzero shift moves it.
- The sigma is measured on the generated frames, and the return says which seed, size and amount produced them.

## Return rule

Private i2i, card id + method + table + numbers + limits. A decline for scope is not a return.
