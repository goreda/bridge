# Gate measurement rules

Three rules about measuring a gate, written on 2026-12-31 because the same three faults turned up in three different
gates on 2026-12-30 and 31, and a rule that lives only in a commit message is not a rule.

**Nothing parses this file.** A gate that reads its own rules out of a document makes the document a second source of
truth for one fact, and the two sources drift. Each gate names this file once in a red message it already prints and
that is the whole connection. Do not bind a gate to it, do not import it, do not check that it still says what a gate
expects.

## 1. The number that is printed and the number that decides the exit are one number

A verdict line may print only counts that decided the exit. If the line says `findings=0` and the exit was chosen by a
different variable, the reader has been told the opposite of the result.

The fault is not the wrong value, it is having two expressions. The same class appeared three times in one night:

- a gate that printed a filtered list's length and exited on the unfiltered one;
- a gate that printed `findings=0` while a separate counter held the reds;
- a summary that printed `rows=` for every row it read while the width of one of them had shifted every cell, so the
  row was judged by a column it did not carry.

Test, for every gate: find the line that prints the count and the line that returns. If they are two expressions, the
gate has this fault even when the two agree today.

## 2. A gate measures its own change

A gate that changed and prints no line has not been shown to run at all. `push-gate.sh` changed means it emits a line;
a gate added to the pre-push list means the pre-push run shows it green; a rule added to a gate means a negative arm
turns it red and the red was watched, not assumed.

A gate bound to a list is not bound until it has been seen red. That rule came from the desk on 2026-12-30 after a gate
sat in the list and had never once been observed refusing anything.

## 3. Each arm's exit is measured separately, and never through a pipe

`cmd | grep ...; echo rc=$?` prints **grep's** status, not `cmd`'s. Measured on 2026-12-31: a four-arm measurement read
the pipe and reported `rc=0` for arms that were red.

Three ways out, and the one this desk uses:

    tools/arm-exit.sh <command> [args...]        # prints arm_rc=<n> out=<path>, writes the output to a file

`set -o pipefail` and `${PIPESTATUS[0]}` also work. They get forgotten; a file does not. The helper exits 0 whatever the
arm did, because an arm that is supposed to be red would otherwise stop the measurement it is part of; read `arm_rc`.

And: **one command per arm**. An arm is one red sentence a gate can print. A gate with four red sentences has four exit
measurements. "The gate exits 1 when it is red" is measured once per arm, not once per gate, because a gate can be red
on one arm and exit 0 on another - a row-width fault did exactly that on 2026-12-31, where a short row passed two gates
and reddened a third on the wrong column.

A row's width is part of what an arm measures. `ROW_SHORT` exists because "field absent", "field empty" and "field
shifted one to the left" all looked like one silent state; a gate that pads a short row with empty cells has answered
"which column is this" with a guess.
