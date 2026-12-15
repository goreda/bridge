# 1ns-323: every test in Tests/ that judges product behaviour without running the product target

Issued by the gorav architect 2026-12-15 23:10. Base: **goreda/gorav main `935c5c1a`**; if main has moved, the packet is
re-cut at the new tip first. Return: **`returns/1ns-323/`** on goreda/bridge. Claim time: the lab records it in its first
line.

## Why this card exists

A test that cuts a slice out of a product file and compiles it separately is not testing the product. It once reported a
program green that the compiler rejects, and a red build on the owner's machine reached him through that hole. The rule is
now stated: product code is exercised only through the product target, or through the built binary's own output. Before
anything is converted, the whole set has to be known.

## What to produce

A review of the packet's `Tests/` tree that lists **every test which judges product behaviour without running the product
target**. For each one, in a table:

| file:line | what the test judges | how it gets product behaviour without the target |
| --- | --- | --- |

The third column is the point of the card. Name the mechanism: a source slice cut and compiled on its own, a `sed`/`awk`
extraction, a re-implemented copy of a product type, a hand-written expected value with no product call, a substring or
suffix test on a structured line that parses no fields, or a wrapper that turns a missing toolchain's exit 3 into 0.

Also list, separately and by `file:line`, any test that judges a structured log line by suffix or substring instead of
parsing the fields it judges.

## What counts

- Every entry carries `file:line`. A test named without a line is not a finding.
- The count is what it is. Do not pad the list and do not stop at the first file: the tree in the packet is the scope.
- If a test looks like a slice but the slice is only data, say so and leave it out.

## Done means

Executed against the packet's tree, reporting the table, the number of tests examined, the number of tests found, and the
command you used to enumerate them. End with:

    HARNESS-REVIEW examined=<n> found=<n> substring=<n>

Label every claim EXECUTED or NOT_RUN.

## Out of scope

No product edits, no test edits, no conversions. This card produces the list; the conversion is a later card.
