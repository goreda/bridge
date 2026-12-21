# implement-node-source-refusal-witness

Project: gorav. Kind: change.
Base: gorav 8fdefc2a

Repository: `goreda/gorav`, main, at `8fdefc2a` (read 06:17 +0300).

**Plan number: not assigned.** The line this card carries is: "plan number not assigned - the plan could not be read".

**Which landed card this completes.** It completes none: no card has ever measured `NodeSourcePreparation`. This is the first test
of that file, and it changes no product behaviour - it adds a witness that makes the product's own refusals nameable.

**Scope: this patch adds `Sources/node-source-tests/main.swift` and the matching `Package.swift` target and product lines. The
product file `Sources/GorAVPlaybackCore/NodeSourcePreparation.swift` is read, never edited.**

**The ask, from gorav architecture's slice (relayed 06:16 +0300) and the desk's read of `goreda/gorav main` at `8fdefc2a`
(06:17 +0300).** `NodeSourcePreparation` answers every failure through one error case carrying a string name
(`SourcePreparationError.kind(String,String)` at `:7`), and the names exist in the file today: `invalid_config` (`:61`),
`request_file` (`:74`), `cancelled` (`:77`), `bad_result` (`:81`), `bad_cache` (`:83`), and the run's own failure string
`timeout` (`:131`). Nothing in the tree asserts any of them, so a rename or a reordering of these refusals is invisible.

| what | value |
| --- | --- |
| the single error case | `:7` `case kind(String,String)` |
| the config refusal | `:61` `kind("invalid_config","")` |
| the request-file refusal | `:74` `kind("request_file","")` |
| the cancel refusal | `:77` `kind("cancelled","")` |
| the result and cache refusals | `:81` `bad_result`, `:83` `bad_cache` |
| the timeout name | `:131` `failure = "timeout"` |
| the Linux gate | `:4` `#if os(Linux)` |
| release removes the directory | `:20` `removeItem(atPath:directory)` |

The scan scope, named: `NodeSourcePreparation.swift` whole, 206 lines at `8fdefc2a` (sha256
`40a089189f...`), searched for refusal names thrown as `kind(...)` (5), the timeout failure string (1), `release()` calls that
remove the directory (1) and Linux gates (3). Nothing else was searched.

## What the change must do

Add an executable target `node-source-tests` (`Sources/node-source-tests/main.swift`) plus its `Package.swift` product and target
lines, which drives `NodeSourcePreparation` with fake node scripts and asserts, by name:
1. the six refusals: `invalid_config`, `request_file`, `bad_result`, `bad_cache`, `cancelled`, `timeout`, each one produced by its
   own fake script and each asserted by the name the product answers;
2. one happy path that produces a small file, then `PreparedLocalMedia.release()` and an assertion that the directory is gone;
3. a failed prepare leaves no file behind in `cacheRoot`, asserted by counting what is there.

If the timeout path answers under a name other than `timeout`, the witness prints the name it actually got; that is a finding, not
a failure to hide. The code is already `#if os(Linux)`.

## What it must not break

Nothing in the product: this card adds a target and a product line, and every existing target in `Package.swift` keeps its
definition. `NodeSourcePreparation.swift` is not edited.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `8fdefc2a`, the acceptance tests named above, and one LEDGER row.
