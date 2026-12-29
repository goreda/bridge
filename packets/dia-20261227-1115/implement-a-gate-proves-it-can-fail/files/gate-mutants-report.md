# Five gates, one mutant: what this desk could measure, and where the rest lives

The card asks for one mutant per gate and a line per gate: KILLED, GATE FIXED, or VACUOUS. Measured 2026-12-29 on
bridge 2f4a8fb55, the answer splits in two, and the split is the deliverable.

## The five gates are not in a tree this desk can open

`manifest_tree_test.py`, `test_gate_manifest.py`, `policy_regen.py`, `architecture.py --check-record` and
`land_records.py` are in none of the trees this desk holds: not the bridge (only `inputs/199h/d5-10/manifest_tree_test.py`,
which is an input copy), not kni, not the instinct private record, not gorav. They live in the gor product tree, which this
desk cannot read. So for those five the honest line is VACUOUS-UNREACHABLE, and it is not a measurement of the gates: it is a
measurement of this desk. Writing a mutant for a gate nobody here can run would be a claim with no subject.

## The rule the card carries has been applied where the gates are reachable

Three bridge gates now carry a two-way arm, each one built so that it fails against the previous gate and passes against
this one, which is the card's own standard:

- `check-bridge-no-source.py` - `tools/test-check-bridge-no-source.py`, arm 4: an incoming file with product paths and no
  parseable row is refused by name. Fails against the previous gate (fails=1), passes against this one (fails=0).
- `check-queue-admission.py` - `tools/test-check-queue-admission.py`, arms 1 to 4: a manifest-named patch one directory
  deeper is a patch; a packet with no patch is still refused; a rule-era packet that meets every rule is ADMITTED; a packet
  with no readable date is UNKNOWN rather than judged. Fails against the previous gate at arm 1, passes against this one.
- `check-landed-built.py` - its own cases, six of them, including a built cell with no membership and a built cell for a
  file the target excludes; the marker summary now prints every value in its vocabulary and the parts sum to rows.

## What this does not settle

It does not settle the five gates the card names. It settles that this desk knows how to build the arm, and it leaves the
five where they are: a session that can open the gor tree has to run them, one line each, in the shape the card asks for.
