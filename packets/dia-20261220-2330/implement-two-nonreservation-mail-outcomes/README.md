# REDACTED packet copy

`files/src/magic-link-routes.mjs` in this packet is **REDACTED**. It differs from its source at exactly one line:

| line | change |
| --- | --- |
| 91 | the literal E2E recipient address in the `E2E_FIXTURE` guard was replaced with `<redacted-recipient>` |

Every other byte is identical to the source pin. `files/redactions.tsv` records the source line hash and the packet
line hash, and `sh run.sh` proves the difference is confined to that line (`copy=REDACTED` in its output).

The applying side must restore line 91 from the base `e64098d537c69678251124e13d3faa963dc8ec88` before patching, and must not copy `<redacted-recipient>`
into the product. The test skeleton never needs the literal: it supplies its own recipient value.

`files/src/magic-link-core.mjs` is byte-exact to its source.
