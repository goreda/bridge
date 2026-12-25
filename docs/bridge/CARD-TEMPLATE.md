# Card template: what a packet's SPEC carries before it is cut

In force from 2026-12-21 02:45 (main's five points after the 02:29 cards came back as verdicts). The gate that measures
this template is `tools/check-card-shape.py`, run by `docs/bridge/precut.sh`; rules 160-164 in `DESK-RULES.md` carry the
reasons.

Every count a card, a receipt or a dispatch line prints names its counter - `7 capture assertions on the green path, 6
wrapper measurements`, never `7 checks` on its own. A number without its counter is the defect class that cost three rounds
on one card (2026-12-22): two counters counted two different things and only one of them was written down.

## 1. The name says what the card wants

| prefix | the card wants | its demand line |
| --- | --- | --- |
| `implement-` | a patch the lab applies to the base, the acceptance tests in the SPEC, one LEDGER row | the implement form below |
| `review-` | an independent read-only review of something already on the tree | the review form below |
| `report-` | evidence gathered and written down, no source change | the review form below |

An `implement-` card never contains the words review, read-only or "uygulama yok" - in the name, the SPEC or the dispatch
sentence. A read-only card never asks for a patch, and is dispatched on its own so a verdict cannot stand where a delivery
was wanted.

## 2. SPEC.md skeleton

```markdown
# <the packet's directory name, exactly>

Project: <middots | gorav | gor | instinct>. Kind: <change | review | report>.
Base: `<gorav|middots|gor|instinct> <that tree's commit at the cut>`

file: <the one file this card changes, by path>
station: <the module that owns that file, named the way the product names it>
new file: <no | yes - and then the neighbour whose naming and internal structure it copies>

The ask, from the <return or card> that named it (<time>): <one paragraph, the seam in the lab's own terms>.

| what | value |
| --- | --- |
| the line that matters | `:N` <the code at that line> |

The scan scope, named: <the files and ranges this card read, the commit they were read at, and what was not searched>.

## What the change must do

1. <one numbered obligation per behaviour the change owes>

## What it must not break

<the shapes and behaviours that stay exactly as they are, with file:line>

Acceptance is measurable in <n> parts: <part; part; part>.

<demand line - the last non-empty line of the file, exactly one of the two forms below>
```

## 3. The demand line, both forms

Implement cards:

```
Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `<base>`, the acceptance tests named above, and one LEDGER row.
```

Review and report cards:

```
Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
```

It begins `Executable acceptance:`, it names a command in backticks, it is the SPEC's last non-empty line, and the SPEC
carries exactly one. The dispatch text repeats it word for word; a dispatch that paraphrases it is the same failure in
another place.

## 4. Before the cut commits

1. `Base:` names the product tree the lab applies the patch to and that tree's commit at the cut, read from the snapshot or
   export the slices come from (today `gorav 4b651d8d`, `middots e64098d5`). The slices in `files/` are cut from that tree,
   not from a snapshot taken earlier in the night. When a newer product main exists and the desk cannot read it, the card
   says so rather than guessing - that is the `mail-status-answer` lesson.
2. `files/pins.tsv` states byte count and sha256 for every shipped slice, and they match the files in the packet.
3. The demand line and the name ask for the same thing.
4. `python3 tools/check-card-shape.py` is green on the packet directories being cut, and `sh docs/bridge/precut.sh` is
   green after it.
5. The queue row carries the handover (rule 159): `lands at main`, `croupier places`, and "am-clean on `<base>`" rather
   than a quoted sha.

## 5. Every card carries its file, its station and its new-file answer

In force from 2026-12-26 01:03, from the owner's 2026-12-25 21:32 question about where code structure sits in the gorav
plan. Rule 35 in `DESK-RULES.md` carries the reason; this section is where a card writer meets it.

Three lines, above the ask, in the SPEC's own block:

```
file: <the one file this card changes, by path>
station: <the module that owns that file, named the way the product names it>
new file: <no | yes - and then the neighbour whose naming and internal structure it copies>
```

A card that names no file is not a card yet. A card that opens a new file without naming its neighbour is returned. A card
whose change is a patch-shaped Swift file is returned rather than cut.

The lines come from the package's structure rule, `CODE-STRUCTURE.md` at goreda/gorav's root (4,761 B, 93 lines, sha256
`e9e48d0dadafcf78ad1b725a47b75842e946a88a639f8487356801c9503b78c6`): one station per candidate, and a station is one module
module directory that the package's source layout names a target. They were written because nothing in the delivered batch carried them: over the 54
delivered card texts measured at 2026-12-25 21:40 +03, `station` appears 0 times and
`neighbour`/`komsu` 0 times, and none of the 6 cards open at that moment carried any of the three lines.

Three cards were re-cut under this rule on 2026-12-26: "the surface has no product reader" (one card that merges four),
`prop-override-policy-no-caller`, and `gorav-import-order`.

What a card can check, and what it cannot: the cut names its base snapshot, so `file:` is checkable as one path that exists
in that snapshot, `station:` as the module the base puts that file in, and `new file:` for the `no` case and for a neighbour that exists
there. Three parts stay outside any check a card carries - that a new file actually copies the neighbour it names, the
station's 150-4,000 line band (which lives in `CODE-STRUCTURE.md`, not in these three lines), and what "patch-shaped"
means. From 2026-12-26 the cut gate reads the three lines: `tools/check-card-shape.py` refuses a card cut on or after that
date that lacks any of them and names the missing line with what the base snapshot says, counts the cards cut before it
that lack them instead of listing them, and is red rather than green when a card's base snapshot cannot be read.

## A return arrives as bytes (owner, 2026-12-22 18:15)

A return is the work, not a message about the work. It arrives as bytes into a place the bridge holds - an archive, a patch, a
capture - and the ledger records where they are: `return_bytes=held:<path>+<sha256>`, `sha-only:<the sha the lab reported>`,
or `none`. A return with `sha-only` or `none` is `returned-no-bytes`, not `returned`, and only `held` enters the integration
queue, because nobody can apply a sha. Measured 2026-12-22: of 44 implement returns, 5 hold the lab's bytes and 39 do not, and
none of 43,597 peer messages in the record carried an attachment. That is why nothing was in the tree.

The card form says it to the lab in the same breath as the dispatch: a return has to arrive as bytes into a place we hold, or it
is a message about work rather than the work.
