# DESK-RULES moved to the private record, 2026-12-28

This guide instructs a reader to run or write a product file, so its filename is the instruction and it cannot be
served from a public surface without naming product files. It moved to the private record with the product source
(Block 2536: product source leaves the public bridge and travels over i2i, and the labs work from whole trees).

The file stays at this path so that the records that cite it still resolve. It carries no product file name and no
instruction: a reader who needs the guide needs the private record, not this page.

## Sweep rules: gates that cannot measure (2027-01-02)

Rules that came out of a measurement going wrong, each named with the night it was learned.
They bind the gates in `tools/` and every reader of a gate's line, including prepush.

## A gate with no population does not print `rows=0`

2027-01-02. `check-a-cut-has-an-owner.py` judges three words and prints one count per word, because
one number cannot carry three. On a night when the third word had no rows at all, its line read
`rows=0` - and prepush's zero-scope reader took that single field as the whole gate's scope. A gate
that had judged 27 rows was reported as passing over nothing.

The rule, in two halves:

1. A word or scope with no rows says so in words - `population=none NOTHING_TO_MEASURE` - and does
   not print a zero in a population field. A zero and an empty population are different facts, and
   only one of them is a measurement.
2. The gate prints its aggregate on its own line before its verdict (`UNOWNED_POPULATION rows=27
   cut=14 not-landed=13 cut_private=0`), and a gate whose total is zero exits 3 with a
   `NOTHING_TO_MEASURE` line instead of a green one.

Watch the token, not just the meaning: prepush classifies a run as not-measured when any line carries
`_(NOTHING|NO_CUT|NO_CUT_PENDING|NO_SPEC)`. A `NOTHING_TO_MEASURE` glued to an underscore turns a
gate that measured 27 rows into one that "could not measure". The word belongs in the line, not in a
token that the classifier reads as the whole verdict.

## No reader takes a whole gate's verdict from the last field of one line

2027-01-02, the same night. A gate may print several populations because it judges several
questions; a reader that reads one of them and calls it the scope is reading a number that was never
offered as a total. Read the aggregate the gate prints for that purpose, and when the gate prints
none, ask for one rather than inferring it.

The same shape has now been found seven times in one night under different names - a count with no
population, a population with no verdict word, a verdict word with no population. Each time the fix
was not a new gate but a line that says what it counted.
## A FREEZE is lifted by a measurement, not by inference (2027-01-02)

The bridge push was frozen while a rig run was in progress, and the freeze rested on one sentence:
the rig reads `goreda/bridge` main. When that sentence was put to the rig, the answer came back
measured: the tree it compiles from is a `tar` snapshot with no `.git`, no remote and no fetch, so a
push to bridge main changes no byte in it. The freeze was lifted on that answer and the four commits
went out.

The rule: **a freeze is lifted the same way it was set - by measuring the sentence the freeze rests
on.** A reader who decides the reason "no longer applies" has lifted a rule by inference, and no one
after them can tell that apart from a freeze that was quietly ignored. Ask the seat the reason names,
and write down what it answered.

## "File not found" asks which repository first (2027-01-02)

Four times in one night a seat reported that a file did not exist, and four times the file existed in
another repository or on another branch. The two witness baselines were never in `goreda/bridge`:
they are `archive/gor/Packages/gorav/checks/*.expected` on the delivery branch of `goreda/instinct`.

The rule: **a "not found" report names the repository and the ref it searched before it names an
absence.** "Not in this tree" is a measurement; "does not exist" is a claim about every tree. The same
holds for a path recalled rather than read: the path is a hint, the tree is the answer.

## A row cites the return, not the message id (2027-01-02)

The G-064 row was corrected to name the lab's return, and the correction carried the return message's id so a
reader could go and find it. `check-bridge-privacy.py` refused the push: `hits=92668` against a baseline of
92667, `MESSAGE_ID=1`. A message id is a restricted value on the public bridge, and a gate that had counted
only the old rows would have let it through.

The rule: **a row cites the return - its stamp, its measurement, its digest - and never the id.** The id lives
in the private record. A citation that resolves is not the same thing as a value that identifies a person's
conversation, and only one of the two may be public.

## "The push is running" and "the push went through" are two different sentences (2027-01-02)

Written three times in one night: a report said the push was under way, a reader took it as landed, and the
row it carried was still the old one at the far end. The second sentence may be written only after the sha has
been read back from origin, and a refusal is written as a refusal with its reason.

The rule: **a push is reported in one of two states - refused, with the gate and its line, or read back from
origin with the sha.** "Running" is a state of this desk's work, not a fact about the repository, and it never
goes into a record as if it were one.

## A tree cannot write something that lives in another tree (2027-01-02)

`check-returned-has-a-return.py` refused G-064's row: `RETURNED_NO_RETURN_ROW`, because a row whose status is
`returned` must name a `returns/` path this tree carries, and G-064's return bytes are in custody, not here -
`goreda/returns-custody` says plainly that nothing in it may be copied into a public tree. The gate was right,
the row was wrong, and the row's word was doing two jobs: "a peer returned the card" and "the bytes are in this
tree". Only the first was true.

The rule: **one word, one fact.** A row says what happened and where the bytes are, and when the two differ the
row carries two statements, not one word that half-fits. The count that reads such rows has to join both sources -
the tree and the custody repository - or a correction in one place moves the number in the other.
