# RETURNS-IN2TINCT

One line per lab return, oldest first. Written when main relays a return from the i2i agent: the bridge never sees
the return itself, so without this file every queue row is born stale.

`card | lab | date | verdict | pin` - card name, the lab that returned it, the date the return arrived, the verdict
(PASS, FAIL, or the limits the lab named), and the packet_commit the return was given for.

A return also marks the card's queue row in the `state` column: `returned <date> <lab>`.

| card | lab | date | verdict | pin |
| --- | --- | --- | --- | --- |
| `middots-eight-files` | in2 | 2026-12-20 | PASS with limit: card text and published inventory both show eight files | `a85db27ca` |
| `middots-export-unique` | in2 | 2026-12-20 | PASS with limit: 75 statically identifiable exports across five files, no duplicate names; loader and runtime not checked | `a85db27ca` |
| `middots-ref-binding` | in2 | 2026-12-20 | PASS with limit: 8/8 inventory rows match the stated snapshot ref; binding to a private source revision not verified | `a85db27ca` |
| `middots-test-coverage` | in2 | 2026-12-20 | PASS with limit: 2/2 files under the test root are in the inventory; tests were not run | `a85db27ca` |
| `middots-cache-token` | in2 | 2026-12-20 | PASS with limit: 55/55 relative uses in the browser files carry the same documented query token; the six uses in service and tests carry none; cache behaviour not measured | `a85db27ca` |
| `middots-import-resolution` | in2 | 2026-12-20 | PASS with limit: 4 of the 47 unique relative specifiers are in the published inventory and 43 resolve outside it; presence in an upstream source or runtime resolution not verified | `a85db27ca` |
