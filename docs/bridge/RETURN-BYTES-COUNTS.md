# How many returns carry bytes: four questions, four numbers

Written 2026-12-30. This file exists because six numbers were quoted for one night as if they answered one question, and
they did not.

## Withdrawn

`93 returns without bytes` is **withdrawn**. It was produced by two different definitions, over two different sets of
rows, by two seats that were not measuring the same thing: one counted rows that name a product file, the other counted
every `SHA256SUMS` and resolved it against its own directory only. The definitions were never written down, so which
number answers which question cannot be recovered from the record.

The numbers themselves stay in the record, with that label and not as a citation:

    withdrawn, definition not recoverable: 252 / 244, 29 / 112 / 93, 261 / 235, 38 / 115 / 108

## What replaces them

Four numbers, each with the definition it was measured under, all taken on 2026-12-30 from this tree. They are not
alternatives to each other. They answer four different questions, and one of them cannot be derived from another.

| question | number | definition |
| --- | --- | --- |
| how many return directories are there? | **498** | directories under `returns/`, counted with `pathlib` over the tree, not rows in any table |
| how many of them are empty? | **0** | a directory with no file anywhere under it, at any depth |
| how many carry a `SHA256SUMS`? | **262** | a directory holding a file named exactly `SHA256SUMS`, at any depth |
| how many name a product file in their text? | **154** | a directory where some `.md`, `.txt`, `.tsv` or `.json` file contains a match for `Sources/<module>/<file>.swift` or `.h` |
| how many files are under `returns/` in total? | **3,617** | every file at any depth, whatever its name |

The same sentence, for a reader who takes one line and stops: **498 directories, none empty, 262 with a manifest, 154
naming a product file, 3,617 files in total - four questions, not four answers to one.**

## What this file does not do

It does not say which returns carry bytes that verify. That question needs a definition of "carries bytes" - a file
inside the directory, a file whose digest is in a manifest, a file whose bytes are also in the product tree - and the
three give different counts. Until one of them is chosen and written down, no number for it is quoted here.
