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
