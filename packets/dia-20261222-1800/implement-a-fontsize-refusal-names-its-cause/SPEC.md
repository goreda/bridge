# implement-a-fontsize-refusal-names-its-cause

Kind: change. The product source this card is about travels **inside this packet** (`files/Sources/`). No recipient grant is
recorded for 1ns, so the card is held for that reason and not for the placement question.

Public placement of product source on the bridge is **under the owner's review and no approval for it is recorded**: the
17:58 remark was a question he was asking, which he said himself at 18:03 ("soru sordum"), and a block recording it as
settled is that block's reading, not his words. The re-cut plan until that is settled: the public side carries a manifest of
the private payload rather than the files, and the source travels in the private payload. This record states the plan; it
will state it as the current state once the re-cut is verified. **The re-cut described here has not been
performed: these cards are source-bearing on main today.**

Base: gorav 4b651d8d8ff6ae24b576a7ca4522f1fafb867bce

Integrator: the gorav architect. Target tree: goreda/gorav main. A return goes into that queue the day it comes back,
and the DISPATCH row gains the landing sha when the change is in the tree - "returned" and "integrated" are two
different states, and this card is not integrated until that sha exists.

The file in `files/Sources/GorAVSubtitles/ASSParser.swift` is that commit's bytes with this card's change applied.

**What is being changed.** A style row's fontsize field is read by `ASSParser.parseFontSize` (line 339 at the base): it
answers `Double?`, and nil is the answer for four different situations - an empty field, a field that is not digits, a
field that is zero, and a digit string too long to be a finite Double. The caller records one reason, "bad fontsize", so the
cause is lost at the seam. The change adds a typed answer that names the cause: `FontSizeParse` carries either the value or
a `FontSizeRefusal` (`.empty`, `.notDigits`, `.notPositive`, `.notFinite`), `ASSParser.fontSize(_:)` returns it, and
`parseFontSize` keeps its own `Double?` signature and its own nil answer for each refusal.

## The question this card answers

does a refused fontsize field name why it was refused, while the shipped nil-returning answer and the document parser's
behaviour stay exactly as they were?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=7`. A run that prints
`n=0`, or a count that is not 7, is not a pass.

## What the capture carries

A capture is `EVIDENCE n=7`, one `CLAIM existing-api=unchanged additions=FontSizeRefusal,FontSizeParse,fontSize` line, and
one `CHECK name=<name> result=PASS` line per check. A line carries each field once. Check names are single tokens, because
the checker reads the first whitespace-delimited token as the name. The count is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it, written to be literally true: the
existing public API is unchanged - same signatures, nothing removed, nothing altered - and the additions are the two
fontsize types and the entry point that returns them, which is this card's subject.

## What this card does not test, and says so

The document parser's handling of a style whose fontsize is refused beyond the one check that it is still skipped, and the
reason string the caller records, are not this card's subject: the card names the refusal at the parse seam and leaves the
caller's wording alone. A capture that asserted the caller's wording would be measuring a different card.

## Secret scan

Every file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. Licensed fonts, captures and specimens are not carried here at all. The line and its
result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVSubtitles/ASSParser.swift`: the `FontSizeRefusal` and `FontSizeParse` types with their cases, the
`fontSize(_:)` entry point that returns the typed answer, and `parseFontSize` re-expressed on top of it with the same
signature and the same nil answers. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, what a caller does with the named refusal, and behaviour beyond the
question above.

## What the packet carries

`files/Sources/GorAVSubtitles/ASSParser.swift` (the product file with the change), `files/witness-main.swift` (the test),
`files/check.py` (measures a returned capture), `files/fixtures/capture-shape.txt` (the record the witness prints on a green
path - shape only, without the closing line the checker does not read), `files/arms.tsv` and `files/mutate.py` (one arm per
rule), `files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`.
`bash run.sh` measures the shape capture green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns a patch to the product file, builds it with its own test target, prints `ALL_CHECKS_PASS n=7`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
