# Two rules about where a cut comes from

2026-12-23, learned on the discard card.

**A rebuild mid-cut is announced in the turn it happens.** If the workspace is reset while an artifact is being cut, the turn
that follows says so, out loud, and names what was rebuilt and from what. A rebuild that goes unmentioned is a re-cut nobody
agreed to: the artifact still looks correct, its bytes are different, and the difference only surfaces when two copies can no
longer be compared. Silence is what turned a rebuild into a silent re-cut.

**A cut that cannot reach the current SPEC stops and asks.** History holds the version someone already decided against, so
taking a card from it reverts a decision while the file still reads as finished. If the current SPEC is not in the workspace,
stop and ask; reaching back into history is not a way to keep cutting.

Both are the same failure in two shapes: the artifact was regenerated from something other than the source the cut was decided
against, and nothing in the record said so.

## The count, as a query rather than a figure

An earlier draft of this file carried a count: nine cards, eleven cut events, nine of nine with a named source, one cut
from history. It is not here, because it cannot be derived from this repository by anyone except the desk that kept it. A
stranger counting cut events for the same day counts packet directories and gets sixteen, plus one that was deleted from the
tip and survives only in history; nothing in the tree records whose cut a packet directory was or which session it belonged
to, so no query separates the desk's eleven from the rest.

What a reader can derive, and should state when quoting it:

    ls -d packets/dia-<date>-*                                  # packet directories the tree holds for that day
    git log --since=<date> --format=%h -- packets/ | wc -l      # commits that wrote packet bytes that day

A number in a rule document is a claim that goes stale silently, and this one was already wrong by the time it was written
down. The rules above do not depend on it: a rebuild that is announced, and a cut that stops rather than reaching into
history, are both true whether the session cut nine cards or sixteen.
## The questions asked before a card ships

From the i2i reader's own pre-dispatch checklist, in its words, because it is the list that actually rejected two cards tonight:

1. What can a stranger infer from the actual public row, the notes and the files - across all of them, not one at a time?
   The answer is a list, one inference per line; "nothing" is an answer that is shown, not asserted.
2. Does the assigned lab have the exact base bytes, not just a description of them?
3. Do the operative examples and the inventory match the shipped fixture and the tree?
4. Were the removed documents runtime dependencies before the tooling was called ready?

And one more, from main: has anyone other than the person who cut the card read it, and can they name one thing they checked
that the cutter had not? Both defects tonight were found by a reader, not by a check, and every check we ran passed both
versions. "Someone looked at it" is not an answer to this question: a reader who found nothing still has to say what they
read, because a question a nod can satisfy is the same failure as a count that is really a cap.

- **A public SPEC states a requirement, never a location.** No `existing`, `current`, `today`, `moved`, `directory`,
  `catch`, `guard`, `function`, no definite `the file` / `the lines`, and no path fragment. `tools/check-spec-location.py`
  fails the cut on one, and precut runs it; if a requirement cannot be stated without those words, it is not a requirement
  yet (main, 2026-12-24).

**A cut asks the question the lint cannot ask: does any sentence here describe what the code does today?** Before a public
half goes out, the cutter reads the requirement paragraph and the "what is being changed" paragraph and answers that one
question sentence by sentence. A sentence that says what the code currently does - even with no forbidden word in it - is
a description of private behaviour, and it belongs in the private assignment, not in the SPEC. This is here because a SPEC
passed the lexical lint with zero findings and was still refused: it described the router's read, its empty-path fallback
and that the parse failure became a value nowhere else, and none of those words are on any list (main, 2026-12-24). The
intake seat asks the same question independently; two readings of the meaning, not one regex read twice.

## returns/ holds notices and pointers, never artifacts (2026-12-24)

A lab's change, its harness, its logs and its receipts are delivered privately and are held in private custody. The
public returns directory records that a return exists, its state and its routing, and nothing that only the private
channel should know: no bytes, no digests of the lab's files, no file names, line references or symbols from the change.
This directory was built as a place to put things and it is a public place - the same mistake as the packets, one
directory over. A return that arrives with artifacts gets a notice in their place, and the artifacts stay in custody.

### The receipt rule is not bureaucracy (proven 2026-12-24, twice)

A return row must name the packet MANIFEST digest of the image the lab measured. That looked like paperwork for two hours
tonight while the desk built a row by hand and could not get the gate to read it. Then 1ns, told the rule once, wrote a row
that passed untouched, and in2, told the same rule, wrote one that passed on its first attempt with no help from us. Two
labs, one rule, no corrections. The gate is what made both possible: it refused every row that did not say which image it
measured, which is the one fact a return cannot be reconstructed without a week later.
