# implement-the-landing-helper-can-land-a-move

Kind: change. This card is the desk's own tree: the helper it names, the fixtures it measures and the ledger it lands into
are all in `goreda/bridge`.

Base: goreda/bridge ef06379ffaa06188b04da7fcadfb5595c9e8abb9

Integrator: the desk. Target tree: `goreda/bridge` main. A return is one patch, the acceptance run and one LEDGER row.

**What is being changed.** `tools/land-patch.sh` lands one patch and refuses when the commit would not carry what the patch
carries. Its third step compares `git diff --cached --numstat` against `git apply --numstat` and refuses on any difference.
That comparison holds for an addition, a modification and - since the deletion fix of 2026-12-25 - a deletion. It does not
hold for a move: `git apply --numstat` reports a rename as one entry with zero lines on both sides, while
`git diff --cached --numstat` reports it as the old path deleted and the new path added unless rename detection is asked for.
So the helper refuses every move, and it refuses it as a statistic mismatch, which reads as "your patch is lying" rather
than "I cannot read a move".

Measured on 2026-12-25 with the patch that renamed `packets/dia-20261225-1130` to `packets/dia-20261225-0739`:

    PATCH-POSTIMAGE-OK 2 file(s) match their index lines
    STAT-MISMATCH expected=4 files +14 -1 actual=6 files +60 -1
    land-patch: not committing. The staged tree is left as it is; nothing was pushed.

The two numbers describe the same patch. The helper refused it, and a person landed it by hand.

## The question this card answers

does the helper land a patch that moves a file, while an addition, a modification, a deletion and a genuinely mismatched
patch keep the answers they give today?

## Requirement

A patch whose only structural difference from the working tree is a move lands: the helper commits, and the commit it makes
shows the move as a move. A patch whose statistics genuinely disagree with the tree still exits 3 with `STAT-MISMATCH`,
because a comparison relaxed until it always passes is not a check. The comparison may ask git to detect renames on the
staged side, or expand the patch side to its delete-and-add form, but whichever it does, the number it prints names the
form it counted.

## What the witness measures

`bash run.sh` builds a scratch repository, copies the helper out of this repository at the card's base, and lands four
patches through it with `--skip-push`:

1. an addition lands;
2. a modification lands;
3. a deletion lands;
4. a pure move lands, and the commit it makes records the move as a rename;
5. a move alongside an edit lands;
6. a move lands in a repository whose staged side cannot see the rename, which is the configuration the real landing hit;
7. a patch whose declared statistics disagree with the tree is still refused with exit 3.

Checks 4 and 6 are red at the cut, for two different reasons and with two different messages: a pure move is refused with
"the patch carries no index lines, so the post-image cannot be verified" (exit 2), and a move in a repository that does not
detect renames on the staged side is refused with `STAT-MISMATCH` (exit 3). Check 7 is the guard that keeps a fix from
becoming a hole.

## What this card does not test, and says so

The helper's push step (exit 4) and its no-source gate (exit 5) are not exercised: both need a remote and a gate this packet
does not carry, and neither is what this card changes. A move that also edits the file is measured as an addition and a
deletion by both sides of the comparison, so it already agrees; this card is about the pure move.

## What the packet carries

`files/check.py`, `files/fixtures/{add,modify,delete,move,move-and-edit}.patch`, `files/arms.tsv`, `files/pins.tsv`,
`files/SECRET-SCAN.txt`.

Executable acceptance: `bash run.sh` inside the packet, and the patch this card asks for is `tools/land-patch.sh` plus one LEDGER row.
