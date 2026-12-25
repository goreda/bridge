# report-node-source-refusals

Project: gorav. Kind: review.
Base: gorav ac632b0278e7cb337b7882f6842d60e152d3e704

Repository: `goreda/gorav`, main, at `ac632b0278e7cb337b7882f6842d60e152d3e704`.

**Plan number: not assigned.** The line this card carries is: "plan number not assigned - the plan could not be read".

**What is measured here is a source fact, not a compile.** Nothing in this card is built or run: no `swiftc`, no `swift build`, no
manifest change, no witness. An earlier cut of this card asked a lab to compile a witness and run it; the lab has no product tree and
cannot build the module graph, so that shape was withdrawn. This card asks only for what the pinned bytes say.

**Scope: read-only, one file.** The lab reads `the product file` at the base above and reports
one line per fact: confirmed with its line numbers, or not present, or NOT_RUN.

**The facts, from the desk's own read of `goreda/gorav main` at the base commit (06:23 +0300).**

| fact | where |
| --- | --- |
| every failure travels through one string-named case | `:7` `public enum SourcePreparationError: Error, Equatable { case kind(String,String) }` |
| `invalid_config` is produced before any child exists | `:61`, the guard on executable, script, cache root and timeout |
| `request_file` is produced before any child exists | `:74`, the request file could not be created |
| the child starts only after those two | `:75` `let raw=try run([...])` |
| `cancelled` is produced with a running child | `:77`, and again at `:93` inside the run |
| `bad_result` and `bad_cache` are produced with a running child | `:81`, `:83` |
| the deadline names itself `timeout` | `:131` `failure = "timeout"` |
| `release()` removes the directory | `:20` `removeItem(atPath:directory)` |

The file is 206 lines, 13346 bytes, sha256 `40a089189f...` at this base; the packet carries it whole as `files/slices/NodeSourcePreparation.swift`.

## What the report must contain

One line per fact: confirmed with the line numbers in the delivered bytes, or not present, or NOT_RUN with the reason. Plus the
sha256 of the file it read, checked against the pin. The distinction the card is built on is stated once and must survive the
report: `invalid_config` and `request_file` are produced with **no child running**, while `cancelled`, `bad_result`, `bad_cache`
and `timeout` belong to a child that did run. A report that says "a fake script produced invalid_config" has measured nothing,
because at `:61` there is no script yet.

## What it must not do

No patch, no edit, no build, no launcher, no witness. Nothing is compiled.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
