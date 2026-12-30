# re-cut-the-sub-file-paths-card-from-a-written-task-not-a-copied-one - a copied TASK.md carries the defects of the packet it was copied from

Block dia-20261230-1302, cut by the croupier on 2026-12-30 at 13:02 +03; card `re-cut-the-sub-file-paths-card-from-a-written-task-not-a-copied-one`. Module: bridge desk. Size S1. integrator: desk
target tree: `goreda/bridge`
toolchain: none - the work is text, read against the packet's own bytes
result line: `TASK_RECUT_OK block_names_own_cut=yes acceptance_names_own_directory=yes copied_timestamp=absent`
runnable: yes - it reads the live packet's TASK.md and answers the three questions

**The one sentence this card exists for.** The packet at
`packets/dia-20261230-1258/implement-the-sub-file-paths-reader-is-called` was cut by copying the withdrawn packet's
`TASK.md`, and it inherited two defects that the copy carried.

## The two defects, measured on that packet's own bytes

1. Line 3 reads "cut by the croupier on 2026-12-30 at 12:58 +03 and corrected at 11:25". A block cut at 12:58 cannot have
   been corrected at 11:25; the timestamp came from the packet the text was copied from.
2. The ledger row says the card's acceptance sentence names its own packet directory. The acceptance section does not name
   any directory. The directory appears only on line 3, so the sentence the re-cut existed for was never written.

The operative files of that packet are correct: `LANDING.txt` names its own directory, `run.sh` carries the packet branch
and prints `source=`, and the runner returns `files_read=32 config_call_sites=6 list_call_sites=0`. The distribution was
released from it. What is wrong is the card's prose, and the prose is what a returning seat reads first.

## What this card asks for

A re-cut whose `TASK.md` is written for the new directory rather than copied from the old one: the block line names the
cut this packet is, with no timestamp it cannot have; and the acceptance section names the packet's own directory, so the
runner and the sentence that describes it agree.

The card does not ask for a copy with the timestamps fixed. A copy with fixed timestamps is still a copy, and the next
defect it carries will be one nobody has found yet.

## Acceptance

(a1) The live packet's block line names its own cut date and time, and carries no timestamp earlier than that cut.
(a2) The acceptance section names the packet's own directory, and `LANDING.txt` names the same one.
(a3) The runner, run from the packet root, prints `source=packet=` when the packet carries a tree and `source=git=` when it
     falls back, and returns `found=32 config_call_sites=6 list_call_sites=0`.
(b) The withdrawn packets for this card stay withdrawn and keep their reasons; this card does not rewrite them.

## Instrument

`bash run.sh` from the packet root: it reads the live packet's `TASK.md` and prints the three answers with the evidence
line each one rests on.

## Landing condition

Additive: one re-cut packet and its ledger rows. No gate is changed, and no withdrawn packet is touched.
