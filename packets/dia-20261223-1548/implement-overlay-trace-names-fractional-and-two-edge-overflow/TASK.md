# implement-overlay-trace-names-fractional-and-two-edge-overflow

Project: gor (the gor tree as vendored in goreda/instinct, `archive/gor`). Kind: change - one rig scenario.

Base: goreda/instinct 745a5905c5, archive/gor subtree.

Add one scenario to the rig: it reads a trace TSV whose rows are a transition id, a box rect and the screen's rect, and it
answers one line per row - `INSIDE <id>` when the box fits, `OUTSIDE <id> <edge>=<amount>` with every edge the box leaves
named and the amount it leaves it by. `SPEC.md` states the seven rules; `files/fixture/` carries the rects and the lines a
correct scenario prints; `files/arms.tsv` names the nine negative arms and the check each one must break.

Run `bash run.sh` first: it needs nothing outside this directory and it prints the checks this packet can measure by itself.
What it cannot measure is the scenario itself - the desk's reference scenario and the nine arms travel in one separate
bundle on the private channel, and the authoritative evidence for this card is the rig's own transcript after your push.

Return, in the shape `files/claim-fields.txt` names: one `EVIDENCE n=` line, the `CLAIM` fields, and one `CHECK name=...
result=` line per check you ran. A capture that reports a pass without the transcript it came from is not a return.
