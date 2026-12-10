# Callerless returns: the desk's row list, 2026-12-10 13:50

Two numbers were in play and they do not confirm each other: 17 callerless in2 returns on the 1ns side and 9 candidates in this desk's queue. The one-line answer, and the rows below are its evidence:

**The 17 and the 9 are different populations, not a subset.** The 17 is defined as REACH rows with an integrated sha on the delivery branch (19) minus the two wired per block dia-20261207-2335 (in2-26, in2-27); the 9 was this desk's queue candidate list. Six of the nine are inside the 17 (in2-21, in2-22, in2-28, in2-30, in2-31, in2-38); the other three are outside it because they carry no integrated sha on the branch (in2-41 pending, in2-45 and in2-17 none per REACH); and eleven of the 17 were never in the queue's nine. So the gap is not eight untracked returns: it is three returns tracked outside the 17 and eleven returns the queue never carried.

Source for the 17 and for every cell below: `returns/1ns-200/TRIAGE-1ns-200.md`, which is in this repository. Its caller claims are NOT_RUN against gorav main (the repository is not publicly readable from the lab); the desk's own gorav main read of 2026-12-10 12:55 confirmed symbol greps only where that document says EXECUTED.

| # | Return | Card exists | Call site exists |
| --- | --- | --- | --- |
| 1 | in2-18 | yes (wired on gorav main, park T1) | yes: SeekLegDriver.swift:80-89 (desk contract, NOT_RUN) |
| 2 | in2-19 | no | proposed only: GorAVEmbeddedSession.swift open(path:), the in2-141 patch, not verified on main |
| 3 | in2-20 | no (dropped b3f064e20) | not applicable: CI tooling, no product call site |
| 4 | in2-36 | no (park T2) | not applicable: CI tooling |
| 5 | in2-37 | no (dropped c65d4c88d) | yes: SeekLegDriver.swift:33-35 (desk contract, NOT_RUN) |
| 6 | in2-39 | split: seek half parked T3, wire half card in2-158 | seek: SeekLegDriver.swift:56 at :61; wire: none in gorav |
| 7 | in2-4 | no (park T4) | gor caller: Sensing.swift HeadTracker.OneEuro, under grain hold 338421ea |
| 8 | in2-6 | no (park T5) | gor caller: Eyes.swift blink, under grain hold 338421ea |
| 9 | in2-21 | no (dropped 15b615528) | none in gorav; would-be caller is the gor wireframe view |
| 10 | in2-22 | no (park T6) | none in gorav; consumed by WireFrameFill (in2-38) |
| 11 | in2-23 | yes: wiring card in2-153 (cut, pending) | none in gorav; caller sits in the gor tree |
| 12 | in2-25 | no (dropped bc44e2035) | none in gorav |
| 13 | in2-28 | no (dropped 5d19167a5) | none in gorav |
| 14 | in2-30 | yes: wiring card in2-152 (cut, pending) | none in gorav |
| 15 | in2-31 | yes: wiring card in2-153 (cut, pending) | none in gorav |
| 16 | in2-34 | yes: call site named by the in2-148 patches | gor: Wireframe.swift, named by the patches, base is the Dec-6 copies |
| 17 | in2-38 | yes: wiring card in2-155 (cut, pending) | none in gorav |

Counts: 17 rows. Card exists for 6 (in2-18 as the wired park, in2-23, in2-30, in2-31, in2-34, in2-38, with in2-39 split and carrying in2-158 for its wire half). A call site exists or is named for 7 (in2-18, in2-19 proposed only, in2-37, in2-39 seek half, in2-4, in2-6, in2-34). Neither for the remaining 4 (in2-20, in2-36 CI tooling; in2-21, in2-25, in2-28 dropped by supersession - five of those are drops or CI, counted as neither).

The three outside the 17, for the record: in2-41 (integrated sha pending), in2-45 (no integrated sha), in2-17 (no integrated sha). None of them is callerless by the 17's definition, because that definition requires presence on the branch.

## 2026-12-10 14:05: the desk table, re-derived after the 1ns-217 return

The lab's table (returns/1ns-217/callerless-triage.tsv) is kept as returned. The desk's own table is `docs/gorav/callerless-triage-desk.tsv`, re-derived from it, sha256 9dee9650f0d78bfe547d8bd76313561ce065eb2b8fd799b7b02fb19ed1db8e5b. It does not say "17 callerless returns" any more. The classes are separate because they are different faults:

| Class | Rows | What it means | What happens next |
| --- | --- | --- | --- |
| caller-row | 1 (in2-39 seek half) | A call site is named: SeekLegDriver.swift:56, `grep -cF 'SeekLegDriver.swift:56' docs/run5-seek-contract.md` = 1 | wiring card; the existing one stands |
| superseded | 5 (in2-20, 21, 25, 28, 37) | A later return replaces the file; the row names a sha | sha probe, then drop |
| absent | 6 (in2-19, 23, 30, 31, 34, 38) | The symbol is in none of the three public gorav trees | download the return or drop it |
| parked | 5 (in2-4, 6, 18, 22, 36) | A desk decision number already settles the row | stays parked |

**absent is not callerless.** A callerless return has its symbol in the tree with no one calling it, which is a wiring gap. An absent row names a symbol the tree does not contain at all, so the return names something that never landed. Folding the two into one number is what produced the wrong count of 17 in the first place; the sentence stays in the table's own header so the next reader does not merge them again.

**The caller column has four values and no fifth:** a `file:line`, a literal `none` (symbol present, no caller), `absent` with the pasted grep beside it, and `NOT_RUN` with the pasted grep beside it.

**The seven zero results, with their own rationale in the row:** none of the seven symbols (GorAVLogLines, WireGlyphRun, WireLogCollector, StampQuads, FaceHoldMachine, WireFrameFill, CropConfig) exists in the public trees. 7 of 7, 432 Swift files scanned on the bridge snapshot, the grep pasted in every row, 0 files. The control symbols prove the search runs: GorAVEmbeddedSession, SubtitleController and FFmpegSoftwareDecoder hit 38, 25 and 78 files. This is the desk's independent re-run, and the return's VERIFICATION.txt reports the same numbers.

**The five drop shas** (in2-20 b3f064e20, in2-21 15b615528, in2-25 bc44e2035, in2-28 5d19167a5, in2-37 c65d4c88d) carry this sentence and nothing stronger: "sha resolves in <repo>, ancestry NOT_RUN". A probe proves the object exists; it does not prove the object holds the code the row names, and it proves nothing about ancestry on the delivery branch. Both limits stay on the row.

**Card planning follows from the class.** For an absent row the card is "download the return or drop it", never "wire it to the call site". A wiring card was cut for in2-153, in2-152 and in2-155 against symbols that are absent from every public tree, so those cards are wrong on their premise and are withdrawn here; they return only if a download shows the symbol.

## 2026-12-10 14:07: correction to the absent class, and the drop row's shape

The section above says an absent row "names something that never landed" and withdraws the wiring cards in2-152, in2-153 and in2-155. That is too strong, and the withdrawal was wrong. Absent from the public trees has two causes and only one of them is "never landed":

- **absent, call site desk-recorded in a tree the desk cannot read.** in2-23 (WireGlyphRun), in2-30 (WireLogCollector), in2-31 (StampQuads) and in2-38 (WireFrameFill) name gor sites: the stamp, wire-log and mesh-fill sites in the private gor tree; in2-34 names Wireframe.swift there too. The symbol is missing from gorav because it belongs in gor. The wiring cards in2-152, in2-153 and in2-155 stand, on the condition that each names its target tree (gor) and states that it cannot be checked against the public gorav trees.
- **absent, no call site anywhere the desk can read.** in2-19: GorAVLogLines is in none of the public trees while its recorded feeder GorAVEmbeddedSession is present (38 files). That is the "never landed" case, and its card is "download the return or drop it", not "wire it".

The sentence to keep is the narrow one: absent from the public trees is not callerless, and it is not proof that nothing landed; it says the desk cannot see the symbol, so the row must say in which tree the symbol would be visible.

### The drop row carries five facts, not one label

A drop row now carries: the full 40-character sha; the repository it resolves in; whether it is an ancestor of the delivery tip (`git merge-base --is-ancestor <sha> cfb07f7f`); the content claim marked NOT_RUN; the supersession claim marked NOT_RUN. A nine-character prefix is a pointer, not an identity: it does not let the next reader find the same object.

A sha that resolves but is not an ancestor of the delivery tip has not landed, so its verdict is NOT_RUN, not drop. The lane resolves and walks ancestry on goreda/instinct; the desk records the outcome it is given and marks the two claims NOT_RUN until someone compares content.

The bridge holds only the nine-character prefixes for in2-20 (b3f064e20), in2-21 (15b615528), in2-25 (bc44e2035), in2-28 (5d19167a5) and in2-37 (c65d4c88d). The full shas are not anywhere in this repo, so the desk cannot write them from its own evidence and will not invent them; the row stays incomplete until the lane returns `git rev-parse` for each.

## 2026-12-10 14:10: five classes, and every absent row carries its scope

A zero without its scope is a guess wearing a measurement's clothes. The table now has five classes and no sixth:

| Class | Rows | Reading |
| --- | --- | --- |
| caller-row | 1 (in2-39 seek half) | a call site is named: SeekLegDriver.swift:56 |
| superseded | 5 (in2-20, 21, 25, 28, 37) | a later return replaces the file; sha probe pending |
| absent | 1 (in2-19) | absent in every searchable tree; no readable tree carries it |
| NOT_RUN + target tree | 5 (in2-23, 30, 31, 34, 38) | not in gorav, belongs to gor, not searched there |
| parked | 5 (in2-4, 6, 18, 22, 36) | a desk decision number already settles it |

The class-4 rows do not say absent, because absent would be a verdict about a tree nobody looked at. They say: not found in gorav, belongs to gor, not searched there, and name the tree where the check happens.

Every absent row carries four things and no fewer: the trees searched (snapshots/LATEST/gorav, snapshots/gorav-d323efd5..., src/gorav@4dbed5f4), the number of Swift files scanned (432), the pattern (pasted in evidence_grep), and the result (0 files). A row that cannot fill all four is not an absent row.

Every card cut from this table names its target tree on its first line and says in its body that it cannot be checked against the public gorav trees when the wiring lives in gor. That is the card's scope, not its caveat: it is what makes the card executable.

## 2026-12-10 14:12: the five superseded rows, measured instead of asserted

Supersession is a content claim, not an ancestry claim, so it is measured by comparing the two payloads: the declared surface of each return (its source files and the symbols they declare) and the number that survives. A row keeps its id and gains "superseded by X"; the landed column then applies to X. Deleting the row would be the way to make a return unfindable later.

| Row | Superseded by | Coverage, measured | Verdict |
| --- | --- | --- | --- |
| in2-21 | in2-25 | 6 of 6 source files, 0 of 160 symbols lost | full |
| in2-25 | in2-28 | 9 of 10 source files; the missing file is WireFrameStepR2Reference.swift, the earlier version kept as a reference; main.swift differs by 51 test-harness locals and declares nothing public in either return | full |
| in2-20 | in2-36 | 9 of 9 source files, 0 of 5 symbols lost | full |
| in2-28 | in2-38 | 3 of 12 source files; 9 files and 165 symbols have no home in in2-38 (FaceHold, FaceHoldMachine, HandDepthStyle, MeshTriangles, TriangleShade, WireCropVariants, WireGlyphRun, WireStroker, WireFrameStepR3Reference) | partial: in2-38 supersedes WireFrameStep.swift only |
| in2-37 | in2-39 | 2 of 5 source files; ExactElapsed.swift, SeekTagAdapter.swift and SeekLandingTests.swift are not carried (54 symbols), yet in2-39 uses ExactElapsed at seek/SeekLandingStateMachine.swift:172, 194 and 338 and SeekTagAdapter at seek/main.swift:4 | partial, and it corrects the desk: the earlier line "ExactElapsed carried forward byte-identical per desk cmp" is wrong |

The landed column is ancestry and belongs to the clone: all five shas sit on lab branches, none is an ancestor of the delivery tip or of instinct main, so landed reads "no" for every one of them today. That is why the two questions are two columns: a return can be superseded in content and still never have landed, and folding them into one column would mark an unlanded return as replaced and finished.

A partial coverage is not a drop. The earlier return's remaining work is still owed, and the row says so instead of disappearing.

## 2026-12-10 14:15: the relation column, three values, and the split row

The relation column has three values and no fourth: **superseded-by** (content coverage: the later return carries the earlier one's surface), **prerequisite-of** (the later return depends on the earlier one and does not carry it), **none**. Superseded is measured by content coverage and says nothing about any tree; landed is ancestry and belongs to the clone. "superseded-by X, landed: no" is not a contradiction: the work was replaced in content and never landed anywhere.

**This column disproves the desk's own earlier sentence** "ExactElapsed carried forward byte-identical per desk cmp". It is wrong: in2-39 uses ExactElapsed at seek/SeekLandingStateMachine.swift:172, 194 and 338 and SeekTagAdapter at seek/main.swift:4, and carries neither file. Read the column, not the sentence.

| Row | Relation | Coverage measured | Landed |
| --- | --- | --- | --- |
| in2-21 | superseded-by in2-25, 15b615528502c539d87e58f97983483e5b8cf8ef | 6 of 6 source files, 0 of 160 symbols lost | no |
| in2-25 | superseded-by in2-28, bc44e2035b998a4c0bd143ef99327de57e23116b | 9 of 10 source files; the missing one is the earlier version kept as a reference | no |
| in2-20 | superseded-by in2-36, b3f064e20e6c2e8cb3812bfcbd03b59b8e08f8af | 9 of 9 source files, 0 of 5 symbols lost | no |
| in2-28 | superseded-by in2-38 for WireFrameStep.swift only, 5d19167a5a2a2a72358fe4caf85835fb76b5dd79 | 3 of 12 source files; nine files and 165 symbols have no home in in2-38 | no |
| in2-28-remainder | none: carried by no later return | the nine files above, split out of in2-28 | n/a (no sha) |
| in2-37 | prerequisite-of in2-39, c65d4c88d86d6f6081edf5bbe9d11aa8ebe06086 | 2 of 5 source files; the three not carried are the files in2-39 depends on | no |

Landed evidence, the same for all five and measured, not assumed: not an ancestor of instinct main 9076b48a (rc=1); not an ancestor of the delivery tip cfb07f7f (rc=1); reachable from 23 branch tips; and the object is absent in gorav at main 5cb5d9a2, read live by ls-remote (431 refs scanned, cat-file absent). The object exists, and it is on no main line.

The gorav main tip for this column is 5cb5d9a27a095a4215bed7be640254c5dc655c81. An earlier value in these records, 3bfae062, was a stale clone ref eight commits behind main and is retired here.

## 2026-12-10 14:18: payload coverage is not tree coverage

The in2-37 row said "the three files are not carried". Measured on the delivery tree cfb07f7f, that reads wrong: SeekTagAdapter.swift and SeekLandingTests.swift are real files under `Tests/SeekLanding/`, and ExactElapsed is an embedded block inside `SeekLandingStateMachine.swift:369-378` (public struct at :378). The call sites at :172, :194 and :338 find that API.

So the gap is payload coverage, not tree coverage: in2-39's payload does not touch those three files. The relation stays prerequisite-of, with that distinction spelled out, because "the tree lacks it" and "the return does not carry it" are different facts with different consequences.

**Integration trap, recorded on the row:** the harness is a single-directory compile of four files in one module. Adding a separate `ExactElapsed.swift` while the embedded block at :369-378 stays would define the type twice in the same module. Either the embedded block is removed or no separate file is added; both together does not compile.

## 2026-12-10 14:20: the column language, and the in2-39 landing verdict

The word in the coverage column is **"not carried by the payload"**, never "missing". They are different claims, and a payload diff can only prove the second one. When the content sits somewhere else in the tree, the row names it with file:line, because a reader who sees "missing" goes hunting for work that does not need doing.

in2-37 is **superseded-in-part** for the seek half, not prerequisite-of: all three dependencies are satisfied in the delivery tree cfb07f7f (SeekTagAdapter.swift and SeekLandingTests.swift as real files under `Tests/SeekLanding/`, ExactElapsed declared at `SeekLandingStateMachine.swift:369-378`), so in2-39 does not depend on in2-37's payload at all. prerequisite-of stays defined here but unused until a real payload dependency shows up.

The landing verdict for in2-39 is in `returns/in2-39/DESK-NOTE-landing.txt`: the embedded block stays, no separate `ExactElapsed.swift`, and the landing runs a grep that must find exactly one declaration and goes red on two. A note that asks for one declaration is not a check; a checker that fails the landing is.

## 2026-12-10 14:19: the lab page, as a distribution channel

The 1ns page and the in2 page both failed to render with "This file could not load" at 14:11 and 14:12; both rendered after a `wait_until=load` reload with a longer wait. The 1ns page's newest entry is still G1185 (13:30), so cards 218-223 have not appeared there. They do not need to: the packets sit in this tree at `packets/dia-20261210-1405/1ns-218` through `1ns-223`, and the lab reads them from here. The page is one distribution channel, not the only one, and a page-load failure does not stop the work.
