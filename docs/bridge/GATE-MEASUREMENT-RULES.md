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

## 4. A gate that changed must show its own line, or the push is refused

Rule 2 is the principle; this is the part with teeth. When a gate file is in the push, that gate has to produce a line
of its own in the same run, and a changed gate with no line refuses the push instead of warning about it.

The alarm for that is `GATE_LANDING_UNPROVEN`, raised in the lane that runs `push-gate.sh`. Neither that file nor that
token is in this repository - `git grep` finds neither, and `push-gate.sh` lives in the `archive/gor` tree - so this
rule states the invariant here and leaves the token where a reader can resolve it. Naming a token this tree cannot
resolve would be the same fault as publishing a sha nobody can fetch.


Why it has to be a refusal, and not a note: a gate that changed and printed nothing has been shown to run zero times,
and until 2026-12-31 a run that printed nothing was indistinguishable from a gate that was never called. In
`tools/bridge-prepush.sh`, `run_gate()` read its counters out of the gate's text, so an empty result incremented
nothing and the gate counted as passed. That hole is closed: `run_gate()` now asks `tools/verdict-class.sh` for the
class of the gate's last line, refuses a run whose class is `none`, and refuses a run whose word and exit disagree. No
output is not a pass, it is an unproven landing.

## 5. A gate may say it could not measure, but it has to say it in words

Silence is not a result, and "could not measure" is not a pass.

Three states look alike from outside a gate and mean different things: it measured and passed, it measured and refused,
and it could not measure. The first two are a verdict. The third is a verdict too, and it is not the first: a run that
found nothing to judge, or could not judge what it found, has established nothing about the tree. It says so in words -
`NOTHING_TO_MEASURE`, `NOT_APPLICABLE`, `NOT_MEASURABLE` - and the pre-push step counts those apart from the passes,
because a night of counting showed a thing nobody measured being read as a thing that passed, and once that number sits
inside the pass count nobody can tell which gate to fix.

What that rule cost to learn, on 2026-12-31: fourteen gates left a line of counters and no pass/fail word; one gate's
verdict was deleted by the pre-push script's own `>/dev/null`; and four exits that mean "this ledger could not be
judged" returned 2 with no word from the family at all. Every one of them read as a pass to the only reader there was.

The threshold lives in one place - `tools/verdict-class.sh` - and the refusal names the class it found, so the reader
learns which of the three states a gate was in rather than that something was wrong somewhere. A threshold written in
two places is two thresholds.
