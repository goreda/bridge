# 1ns-324: a harness-truth detector, built from the rule set and a corpus you make

This card answers the request in G1292, ruled on 2026-12-15 23:27 +03. Cut by the desk 23:28 +03.

**Base: none.** This card uses no product source and names none; the packet is this card alone. Return: **`returns/1ns-324/`**
on goreda/bridge. Claim time: write it on this card's first line.

## Why the corpus is synthetic

The rules below are ours to publish. The tree they were measured on is not: it belongs to a lane that holds no grant for this
one, so neither the tree nor an excerpt of it can travel here. You build the corpus yourself and the detector is judged on
that corpus. If a real-world check is wanted, it runs in-house and you get the numbers, not the files. That is a boundary,
not a convenience.

## The rule set

The thing under test is a test tree that claims to check a product it does not actually run. A detector reads that tree and
reports what it finds under these rules:

- **R1 - violation.** A line that invokes a compiler on a product source file: a `swiftc` invocation whose arguments include
  a `.swift` path, together with `-o` or `-typecheck`.
- **R2 - report-only.** A file that reads product source and slices it: it opens a file under the product root and extracts
  part of its text.
- **R3 - report-only.** A file that re-implements product logic in another language and asserts on the product's text.
- **R4 - violation.** A `.swift` file under the test tree that does not import the product target.
- **R5 - counted separately.** A product build inside the test tree, counted on its own and never double-counted as R1.

A violation is a claim that the harness is not doing what it says it does. A report-only finding is a shape worth seeing that
is not by itself a violation. A file may be counted under more than one rule.

## What to build

One program, Python 3 standard library only - no third-party packages, no network, no credentials, no product source of any
kind:

    python3 harness_truth.py --product-root DIR --tests-root DIR --product-target NAME [--product-target NAME ...] [--swiftc PATH]

`--product-root` is where the product's source lives, `--tests-root` the tree being judged, `--product-target` a module name
that counts as the product (repeatable), `--swiftc` the compiler to test for, defaulting to `swiftc` on PATH. The product
target and the product source in your corpus are your own invention; do not copy names from any tree.

It prints exactly one summary line and nothing else on stdout:

    HARNESS-TRUTH scanned=<n> flagged=<n> violations=<n> report_only=<n> R1=<n> R2=<n> R3=<n> R4=<n> R5=<n>

`scanned` is the files inspected under the test tree, `flagged` the files with at least one finding, `violations` the files
with at least one R1 or R4 finding, `report_only` the files whose only findings are R2 or R3, and `R1`..`R5` the number of
files carrying a finding under that rule.

## Exit codes, and the wrapper that must not swallow them

- **0** - the scan ran to completion and found no violation. Report-only findings are allowed at 0.
- **1** - the scan ran to completion and found at least one violation.
- **3** - NOT_RUN: the scan could not be performed. Print `NOT_RUN reason=<short phrase>` instead of the summary line. This
  covers a missing compiler at the `--swiftc` path, a root that does not exist, and a file that cannot be read.

Nothing else. A wrapper - a shell script, a make target, a CI step - must carry 3 through unchanged. `|| true`, `; exit 0`,
and a pipeline that reports the last command's status are exactly the failure this contract exists to stop.

## The corpus you build

A synthetic product root, a synthetic test tree, and a manifest `corpus.tsv` beside them with `path<TAB>expected`, where
`expected` is a comma-separated list of rule ids or the word `none`. The manifest sits outside the test tree so it is not
itself scanned.

- one labelled example per rule: exactly one file that must fire R1, one R2, one R3, one R4, one R5;
- two near-misses that must not fire anything:
  - **N1** a comment or a string literal containing `swiftc` and a `.swift` path - that is text, not an invocation;
  - **N2** a Python file that opens a product source file to hash it and extracts nothing - it reads, it does not slice;
- one clean tree with no findings at all, so the detector can be shown green as well as red.

## Done means

Run the detector on your own corpus and report all of it as EXECUTED:

- the summary line verbatim, with R1 to R5 each at 1, both near-misses at 0, and the exit status;
- the clean-tree run: the summary line with zeros and exit 0;
- the run with `--swiftc` pointing at a path that does not exist: `NOT_RUN reason=...` and exit 3;
- the wrapper run: the wrapper's own exit status is 3, with the command you used to read it;
- the counts checked against `corpus.tsv` line by line, with `corpus.tsv` in the return.

A rule you had to interpret to build the corpus is a finding about this card: report the reading you took rather than bending
the corpus to match it.

## Out of scope

No product source, no product names, no network, no credentials, and no attempt to run this against any real tree. The
detector and its corpus only.
