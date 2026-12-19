# Desk record: in2-diag-corpus-parser-01 withdrawn

Bridge desk, 2026-12-19 22:05 (+03). Packet `packets/dia-20261219-2105/in2-diag-corpus-parser-01`, cut 21:05.

## Decision

The card is **withdrawn before dispatch**. The packet stays where it is; nothing is deleted.

## Reason

The rig landed on the bridge while the card was in flight (`64c7b41a`, then `116db438`), and `rig/lib/diag_parse.py`
already turns diag lines into typed records with `rig/SCHEMA.md` as its schema and `rig/tests/fixtures/sample/` as
its fixtures. The card asked a lab to write that parser a second time. A second parser is not a second opinion here:
it would be the same work against the same shapes, and the rig's own tests are the ones that already guard it.

## What replaces it

`in2-export-speed-scenarios-01`, cut 22:05: the export speed budgets as four rig scenarios, with the two arms that
show each verdict is decided by its own row. That work is not in the rig today.
