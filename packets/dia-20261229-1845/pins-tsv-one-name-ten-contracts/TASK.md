# pins-tsv-one-name-ten-contracts

delivers: patch from the desk - one change to `tools/check-pins-carriage.py`, plus whatever the measurement shows
must change beside it. This packet is cut before the work, so it carries the name of what will come, not a patch.
Integrator: desk. Target tree: goreda/bridge. The landing input is the desk's patch against
`tools/check-pins-carriage.py`, delivered with this card's name on it.

Read `SPEC.md` first. It carries the measurement this card rests on: 274 `files/pins.tsv` in the tree, **ten**
distinct headers, and a gate that reads column **position** instead of column **name**.

The defect, in one sentence: `check-pins-carriage.py` takes `f[1]` and counts it only when it starts with `files/`,
so a pins file whose second column is `file` or `line` contributes nothing - neither as debt nor as clean - and the
gate reports a number over a population it did not read.

Order, because each step needs the one before it:

1. **Read by name.** The gate resolves the shipped-file column by its header name, per file, and refuses a file whose
   header it cannot place (`PINS_HEADER_UNPLACED <packet> <header>`), instead of silently reading position 2.
2. **Name what it did not read.** `PINS_UNREAD schema=<header> rows=<n>` for every header shape it did not measure,
   and the debt line carries `of <total> rows, <n> unread`.
3. **One contract, or ten named ones.** Either the tree is brought to one schema (a separate decision, made on the
   measurement) or the ten are declared here by name, each with what its second column means.

The acceptance is the gate's own output in both directions: a pins file whose second column is `line` is either read
by name or printed as unread, and a file whose `shipped_file` row names a missing path is still red.
