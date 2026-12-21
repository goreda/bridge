# implement-counts-rows-wait-for-a-complete-count

Project: gor. Kind: measure.
Base: gor 0c4100db1

What `--counts` can place on a `(path, rule)` key, and when its rows stop being a count table: 29 of the gate's 40
violation families are owned and 29 of 29 reach a full key, 22 through `rel_of` and 7 through a branch in
`count_key`; and the mode prints its rows before it decides the count was complete, so one unreadable Swift file
yields the same three rows as a complete tree and then `COUNTS INCOMPLETE` with exit 1.

**This image is a measurement, not a change.** The gate travels as the tree ships it; the nine checks model the key
map over the literal families and run the gate over two fixture trees. The product is NOT_RUN.

Checks: 9, all green (`bash run.sh`). Fields the claim turns on: `count_key`, `rel_of`, `COUNTS INCOMPLETE`,
`sorted(counts)` - `files/claim-fields.txt`, read by `files/check.py`.
