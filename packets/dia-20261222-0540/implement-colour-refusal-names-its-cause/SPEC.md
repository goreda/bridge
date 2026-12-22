# implement-colour-refusal-names-its-cause

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/ASSParser.swift`).

Base: gorav 4b651d8d

The ask, from the pool row `cand-1ns-416` (`ASSParser.swift:363`, `nil-for-failure`, 137 consumers): `parseColour` answers
`UInt32?`, so "this line carried no colour" and "this line carried a colour I could not read" are the same answer, `nil`.
A caller cannot tell a style line with no override colour from a typo in the hex payload.

Pre-check, as each cut carries one: nothing in the tree names a colour refusal. `grep -rn 'ColourRefusal\|ColourOutcome'
Sources/GorAVSubtitles` on `4b651d8d` answers nothing, and `parseColour` has one answer for every failure.

## What the change must do

1. Name every refusal in a typed outcome: `ColourOutcome.argb(UInt32)` for an accepted colour, and
   `ColourOutcome.refused(ColourRefusal)` for a refusal, where `ColourRefusal` separates the three shipped refusals:
   `notOverrideColour` (no `&H` prefix), `wrongLength(Int)` (not 6 and not 8 digits, carrying the length it saw), and
   `notHexadecimal` (a payload character that is not a hex digit).
2. Keep the shipped read exactly as it is: `parseColour(_:) -> UInt32?` keeps its signature, answers the same value for an
   accepted colour, and answers `nil` for every refusal. This card adds the named outcome; it does not change what shipped
   code sees.
3. Keep the accepted value the shipped one: `&HBBGGRR` -> AARRGGBB with alpha 0, `&HAABBGGRR` -> its own alpha, packed as
   `(aa << 24) | (rr << 16) | (gg << 8) | bb`.

## What it must not break

No clamp, no default-to-black, no fall back to the previous colour. A refusal is an answer that names its cause; it never
becomes a value. `parseColour` keeps answering `nil`, so no shipped caller changes behaviour.

## The package

`files/candidate/ASSParserColour.swift` carries the shipped `parseColour` body (the guard order, the 6-or-8 rule and the
packing are the tree's) with the new outcome beside it. `files/witness/main.swift` is the seven-case witness:
a 6-digit value, its outcome, an 8-digit value with alpha, and the three refusals each named plus the shipped read still
`nil`. `files/fixture/arm1..arm3` are the three negative arms; `files/check.py` reads the candidate for the three text
properties `run.sh` reports; `files/arms.tsv` says which check each arm must break.

## What the lab owes

A patch against `ASSParser.swift` on `4b651d8d` that adds `ColourRefusal`, `ColourOutcome` and `parseColourOutcome`, and
routes the shipped `parseColour` through it without changing its signature or its answers - rebasing and saying so if these
lines have moved - plus a witness target the lab builds and runs on its own toolchain, the three negative arms in the shape
this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` here and every check is green with each arm red on its own check only;
the lab builds and runs `files/witness/main.swift` and prints `WITNESS CLEAN 7`; the patch lands on `4b651d8d` with its
LEDGER row, and the tree's own suite stays green.
