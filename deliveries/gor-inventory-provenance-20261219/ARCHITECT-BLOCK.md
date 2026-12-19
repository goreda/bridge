# Block: the shipped mpv surface inventory cannot be reproduced at the revision it names

Measured today against gor `a8153e1a6654b3c6143a6669b77055cef88b3b69`, with the inventory generator
that ships in that tree.

- The generator's two Swift passes scan `Sources/gor/*.swift`, which matches **zero** files at this
  revision: every Swift source sits one directory down. Its output is 522 rows, from the Lua scripts
  and `input.conf` only.
- With both passes made recursive, the generator produces **1,091** rows, byte-identical across two
  runs (sha256 `8c68135a2be4f497b720e00e…`).
- Against the shipped **1,079**-row table: **435** rows identical, **644** shipped rows do not
  reproduce, **656** rows are new, **0** names lost, **5** names added.
- The row movement is a consistent line shift, not noise: for `(kind, name, file)` groups present on
  both sides, the most common shifts are 0:435, +3:213, +4:124, +5:106, +1:105, +2:99.

So the shipped table was produced from a different revision of the source than the one it is filed
under. Its names describe this tree; its `file:line` references do not.

**Open question for the record:** which revision or tree produced the shipped 1,079 rows, and does its
line identity hold there? Not answered here, and not guessed.

Every affected row is listed by name in `delta-not-reproducible.tsv` and `delta-new.tsv` beside this
file.
