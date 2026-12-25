# report-middots-test-surfaces-and-what-their-green-means

Project: middots. Kind: review.
Base: middots a9bb2dfc

**Which landed card this completes.** None, and it changes nothing: read-only, no product edit, no lab page. It answers the
desk's own question, put to it at 08:32 - whether the defect class seen in the delivery tree ("a control's green means it saw
nothing") repeats on the in2 side - and the answer is written here with the bytes that support it.

**The class, named before it was searched.** A control can be green without having judged anything: the judge reads an exit
code rather than the witness line, the witness prints its PASS before the last step, or a capture like `out=$(cmd)` runs under
`-e` and the failure never reaches the judge. The heaviest 1ns finding was this shape: `build.sh:2522-2523` said a suite had no
entry point while its `run_all.py` sat beside the tests.

**Scope: read-only, middots at the base commit.** Every file named here was read at `a9bb2dfc`; the runner surface is the
repository's own tooling - `tools/` (11 files) and `service/tools/` (16 files) - because those are where a test runner would live.

## The findings

**1. Exactly one of the 27 tool files carries a test runner.** `service/tools/known-red.mjs:50` builds its list with
`readdirSync(testDir).filter((f) => /\.test\.mjs$/.test(f))`, i.e. `service/test/*.test.mjs` only, and `:53` passes that list
positionally: `execFileSync(process.execPath, ['--test', '--test-reporter=tap', ...files], ...)`. The other 26 files carry neither
`--test` nor `tests/`; `files/slices/surfaces.tsv` holds each one's line count, byte count and digest, so the absence is checkable
rather than asserted.

**2. The root `tests/` is named by no runner.** It holds 8 `.test.mjs` files with 204 `assert` occurrences between them; 5 end with
a `console.log('... PASS')` line and 3 end on a closing brace. So on this side the class is not "green means I saw nothing" - it is
"no green is ever produced for this directory at all". `tests/share-presentation-169.test.mjs:18` is the shape of the pass line.

**3. The runner does guard the silent case, and that is recorded, not smoothed over.** `known-red.mjs:77` exits 1 when the TAP
parse produced neither a red nor a green: `no TAP results parsed: the suite printed nothing usable`. On the class this card is
about, this file is careful, and the card says so.

**4. The gap that guard does not cover.** `known-red.mjs:53` passes the globbed list positionally, so an empty `service/test`
turns the command into `node --test` with no file argument. Node then discovers tests on its own from the working directory, and
the desk measured what that produces on node `v22.24.0`: in a tree holding `tests/a.test.mjs`, `node --test` with no argument
reports `# pass 1`, `# fail 0`, rc 0. In this repository that means an empty `service/test` would report the ROOT suite's count as
the service suite's green - the class arriving through the runner's own green rather than through a skipped check.

## What the desk did not do, named

It did not run middots' suite: the desk holds slices, not a checkout, and the root tests import siblings under dated directories
(`tests/share-presentation-169.test.mjs:2` imports `../20261210-mailing-middots-r1/share.js`), so a run here would fail for the
import path rather than for a behaviour. The discovery measurement in finding 4 is on a two-file fixture, not on middots. No claim
is made that any test passes or fails.

## The three layers, apart

The source fact is the table above, checkable at `a9bb2dfc`. The lab's own run is its own box, which holds node and the checkout:
finding 4 is the one it can settle on the real tree by emptying nothing and simply running `node --test` from the repository root.
The real-tree module build is not in this card: nothing here is compiled.

## What the report must contain

One line per finding: confirmed with the line numbers in the delivered bytes, or not present, or NOT_RUN with the reason. Plus any
runner this card missed, named by path - a missing runner is a finding, not a gap.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
