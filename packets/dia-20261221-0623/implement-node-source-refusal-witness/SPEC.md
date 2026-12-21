# implement-node-source-refusal-witness

Project: gorav. Kind: change.
Base: gorav ac632b0278e7cb337b7882f6842d60e152d3e704

Repository: `goreda/gorav`, main, at `ac632b0278e7cb337b7882f6842d60e152d3e704`.

**Plan number: not assigned.** The line this card carries is: "plan number not assigned - the plan could not be read".

**Which landed card this completes.** It completes none: no card has ever measured `NodeSourcePreparation`. This is the first
witness of that file and it changes no product behaviour.

**Scope: this patch adds the witness source and its test only. The `Package.swift` target line and product line are the desk's
work, not the lab's.** One card per manifest: two cards that each carry a manifest hunk force the desk to merge them, and last time
that produced 88 build errors. So the packet carries the witness and a control script that compiles it against the product sources
directly, and the lab runs that without waiting for the desk.

**The ask, from gorav architecture's slice (relayed 06:16 +0300) and the desk's read of `goreda/gorav main` (06:23 +0300).**
`NodeSourcePreparation` answers every failure through one error case carrying a string name
(`SourcePreparationError.kind(String,String)` at `:7`). Two of the names are produced **before any child process exists**:
`invalid_config` at `:61` (the guard on the executable, script, cache root and timeout) and `request_file` at `:74` (the request
file could not be created); the child is started only at `:75`. The other four belong to a child that really ran: `cancelled`
(`:77`, and again at `:93` while it runs), `bad_result` (`:81`), `bad_cache` (`:83`), and the run's own failure string `timeout`
(`:131`). Nothing in the tree asserts any of this.

| what | value |
| --- | --- |
| the single error case | `:7` `case kind(String,String)` |
| before the child: the config guard | `:61` `kind("invalid_config","")` |
| before the child: the request file | `:74` `kind("request_file","")` |
| where the child starts | `:75` `let raw=try run([...])` |
| with a running child: cancel | `:77`, and `:93` inside the run |
| with a running child: bad result, bad cache | `:81`, `:83` |
| with a running child: the deadline | `:131` `failure = "timeout"` |
| release removes the directory | `:20` `removeItem(atPath:directory)` |

The scan scope, named: `NodeSourcePreparation.swift` whole, 206 lines at the base commit (sha256 `40a089189f...`), searched for
refusal names thrown before the child starts (2), names set by a running child (4), the timeout failure string (1) and `release()`
calls that remove the directory (1). Nothing else was searched.

## What the change must do

Add `Sources/node-source-tests/main.swift` and the control script that compiles it against the product sources, and assert:
1. **before the child exists**: `invalid_config` and `request_file` are produced from input alone, and the assertion is that the
   child never started, not that a script answered. A fake script cannot stand behind these two: there is nothing running yet;
2. **with a child that really runs**: fake node scripts produce `bad_result`, `bad_cache`, `cancelled` and `timeout`, each asserted
   by the name the product answers. If the timeout path answers under a name other than `timeout`, the witness prints the name it
   actually got, and that is a finding, not something to hide;
3. one happy path that produces a small file, then `PreparedLocalMedia.release()` and an assertion that the directory is gone;
4. a failed prepare leaves no file behind in `cacheRoot`, asserted by counting what is there.

The difference between "a script ran and answered" and "nothing ran at all" is exactly what this card measures, so the two
families must stay apart in the witness.

## What it must not break

Nothing in the product: `NodeSourcePreparation.swift` is not edited, and no manifest line is touched by this patch.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to the base above, the acceptance tests named above, and one LEDGER row.
