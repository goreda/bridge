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

## A return arrives as bytes (owner, 2026-12-22 18:15)

A return is the work, not a message about the work. It arrives as bytes into a place the bridge holds - an archive, a patch, a
capture - and the ledger records where they are: `return_bytes=held:<path>+<sha256>`, `sha-only:<the sha the lab reported>`,
or `none`. A return with `sha-only` or `none` is `returned-no-bytes`, not `returned`, and only `held` enters the integration
queue, because nobody can apply a sha. Measured 2026-12-22: of 44 implement returns, 5 hold the lab's bytes and 39 do not, and
none of 43,597 peer messages in the record carried an attachment. That is why nothing was in the tree.

The card form says it to the lab in the same breath as the dispatch: a return has to arrive as bytes into a place we hold, or it
is a message about work rather than the work.
