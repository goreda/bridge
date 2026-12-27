# implement-a-gate-proves-it-can-fail - five gates are green behind one mutant, and green behind one mutant is one gate

Cut 2026-12-27 11:15 +03. A desk card: the gates are the bridge's own, and the card is worked on the bridge. No lab queue.

## The observable defect

Measured 2026-12-25 14:19 (baseline for this card): of the five gates that matter, only `manifest_tree_test.py` has a
mutant behind it. `test_gate_manifest.py` names `mutants.py` as a helper and carries no mutant of its own;
`policy_regen.py` is a two-way control but not a mutant; `architecture.py --check-record` and `land_records.py` are
one-way comparisons with no mutant at all.

So "five rc 0" at a ref means five comparisons agree AT THAT REF. It does not mean five gates catch a regression. The
difference is the whole of this card, and it is the day's own lesson: 2026-12-27, four times an instrument produced a
reasonable number that was read as a product defect (a Darwin stub, a stub XCTest twice, the KNI detector), and once a
gate refused legitimate work (rule 52). In every case the gate was green and nobody asked what the green proved.

## The change

One mutant per gate, and a run that shows the mutant turning THAT gate red. Three outcomes per gate, one line each:

- KILLED: the mutant is described and the gate goes red on it;
- GATE FIXED: the mutant does not go red, and the gate is what gets fixed - a mutant that cannot fire shows the gate
  measures nothing;
- VACUOUS: the gate's subject does not exist at this ref, so its green proves nothing here. The line carries two
  things: that it is vacuous and WHY, named; and the ref or the smallest setup at which the subject does exist, so the
  gate is not left vacuous and unnoticed for another round.

## The report line changes with it

"Five gates green" is retired as a sentence. The line reads `N proven, M vacuous`, because "five green" and "two green,
three empty" read the same way today, and that is the fault this card exists to close.

## Acceptance

- one line per gate: the mutant, and whether it went red;
- the summary line counts proven and vacuous, and a vacuous gate carries its subject's location or the setup that
  creates it;
- a gate that a mutant cannot move is named as fixed, with what was wrong with it.

## NOT_RUN

- No lab: bridge tooling.

runnable=no reason=the card asks a lab to write the gate and its failing case; the desk cuts the task, not the lab build. A packet without run.sh is a task packet, and the queue already names that state not_built.
