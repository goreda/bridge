# RETURNS-IN2TINCT

One line per lab return, oldest first. Written when main relays a return from the i2i agent: the bridge never sees
the return itself, so without this file every queue row is born stale.

`card | lab | date | verdict | pin` - card name, the lab that returned it, the date the return arrived, the verdict
(PASS, FAIL, or the limits the lab named), and the packet_commit the return was given for.

A return also marks the card's queue row in the `state` column: `returned <date> <lab>`.

| card | lab | date | verdict | pin |
| --- | --- | --- | --- | --- |
