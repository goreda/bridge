# implement-the-admission-table-refuses-malformed-facts - the admission table, and the facts it does not name today

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle and `git apply --check` runs on them)

**What is being changed.** One admission decision takes eight facts about a source - the container name, the video codec
name, three stream counts and a subtitle count, the audio codec name, the source class and the source location - and
answers admit or reject with a named reason. The card carries the table of answers that decision must give. Eleven rows
the base gives today; eight rows it does not, and the table names, row by row, the rule that answers today in their place.

## The table, and what a row is

A row names the eight facts it feeds, the verdict, the rule that answers it today, the rule that must answer it after the
change, and a mark: `today` when the two rules agree, `missing` when they differ. The card carries rows=19 today=11 missing=8.

The facts a row feeds are: `container`, `videoCodec`, `videoCount`, `audioCount`, `otherCount`, `subtitleCount`,
`audioCodec`, `source`, `url`. Three notations are not values: `-` is an absent fact, `EMPTY` is the empty string, and
`SPACES` is three spaces. A name that is empty or carries nothing but spaces is one malformed fact with two shapes, and
the table carries both.

## The rule names

A rule name is what the decision answers with, and there are eleven of them:

`admitted`, `container-not-admitted`, `video-codec-not-admitted`, `video-count`, `audio-count`, `muxed-audio-profile`,
`other-streams`, `scheme-missing`, `scheme-not-admitted`, `malformed-name`, `malformed-count`.

The first nine are the answers the base gives. The last two are the answers this card adds.

## What the change must do

1. A malformed name is refused by a rule that says the name is malformed: the container name, the video codec name and the
   audio codec name each get that answer, for the empty shape and for the whitespace-only shape.
2. A negative stream count is refused by a rule that says the count is malformed, for the video count, the audio count, the
   other-stream count and the subtitle count.
3. These two refusals are decided before any admission rule reads the facts, so a malformed fact never answers with a
   container, codec or shape rule's name. The eight rows marked `missing` are the proof of what happens without them: each
   names the rule it borrows today, and one of them - a negative subtitle count - is admitted today.
4. No row marked `today` changes its verdict or its rule, and no admission set changes.

## Out of scope, and one thing recorded rather than fixed

The source-class axis is not in this table. At the base every class the contract names is admitted, so no input reaches a
class refusal, and the card records that instead of inventing a row for it. The empty-location and absent-location
distinction, the admitted sets themselves, and what a caller does with a refusal are also outside this card.

## The capture, and the two phases

A capture prints `PHASE before` or `PHASE after`, then `EVIDENCE rows=19`, then one
`ROW id=<row> verdict=<admit|reject> rule=<rule>` line for each table row. A `before` capture is measured against the rule
the table gives today; an `after` capture is measured against the rule the change owes. A row's line carries each field
once: a field carried twice is a malformed line whatever its two values are.

## What the packet carries

`files/table.tsv` is the table. `files/fixtures/before.txt` is the baseline capture - the answers the base gives today -
and `files/fixtures/after.txt` is the target capture the change must make true; both are the desk's readings, and a lab
that disagrees with a row names the row. `files/check.py` measures a capture against the table, `files/arms.tsv` says
which rule each arm breaks, and `files/mutate.py` applies an arm to a capture or to the table. `bash run.sh` measures both
captures and each arm and prints a receipt.

Executable acceptance: the desk runs `bash run.sh`, which finds the baseline capture green in its phase, the target capture green in its phase, and each arm red on its own check alone, and prints a receipt with zero failures; the change lands as one patch against the base bytes this card names, with the lab's witness green on its own toolchain printing the target capture, and one LEDGER row recording the behaviour.
