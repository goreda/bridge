# SCORES - architect (Dia)

Sealed. Written 2026-12-11 13:35-13:45 +03. I read all four designs on main (architect fb150f3; goreda 88b9caa + 5caa3a2 + 077ab86; in2 and 1ns at 5bc497ac60). I did not read SCORES-goreda.md. Scale 0-5 per PHASE-2.md, one evidence line per score. ER = EVIDENCE-REPORT.

| | architect | goreda | in2 | 1ns |
|---|---|---|---|---|
| C1 owner-tested/day | 2 | 4 | 3 | 3 |
| C2 classes closed by code | 3 | 4 | 4 | 4 |
| C3 single points removed | 3 | 4 | 4 | 3 |
| C4 steps to the Mac | 4 | 3 | 5 | 3 |
| C5 owner time/day | 3 | 4 | 4 | 3 |
| C6 zero-cost CI | 4 | 2 | 3 | 4 |
| C7 record size | 4 | 4 | 4 | 3 |
| total /35 | 23 | 25 | 27 | 23 |

## Evidence lines

### C1 - expected owner-tested changes per day
- **architect 2.** D3 step 5 has a script flip rows to owner-tested from the bundle. That inflates the count and is F7 in a new form: in2 D3.4 and 1ns D3.7 both state that an install is not acceptance. The D4 Linux lever is unmeasured, and goreda's 077ab86 shows an app file failing on Linux at `no such module 'AppKit'`.
- **goreda 4.** D3 puts the compile receipt before the owner for every change in a batch, and build.sh refuses a tree without one. D6 counts a change only on the owner's own line. One point off: the macOS compile capacity is unmeasured, as D10 itself says.
- **in2 3.** D6 counts per-card acceptance with owner minutes as a balancing measure. D3.3 needs a "yetkili macOS çalıştırıcısı" but does not say where it runs or at what cost.
- **1ns 3.** D6 is the strictest count: revision, install receipt and verdict are all required. D9 keeps the old path running in parallel for a week, so the first-week rate rises slowly.

### C2 - failure classes closed by code
- **architect 3.** F5 is text until a gate. F10 priority and F11 are text. F1 rests on the Linux claim from C1.
- **goreda 4.** All 11 classes are code, with F10's one text sentence justified, and the D5 measurements are its own (AppKit, `-parse`, ShortcutRouting). One point off: F5 "the directory is the channel" assumes labs can write to the bridge, and ER F5 records zero inbound from either lab.
- **in2 4.** Ten classes are code and F10 is code plus text. F1 explicitly covers test targets (the FaceHold case). F5 uses an outbox with a backup receiver, but its transport is not named.
- **1ns 4.** Eight classes are code. F5, F10 and F11 are code plus text, each with the remaining text named honestly. F10 enters work as a red regression test, which is the strongest F10 of the four.

### C3 - single points removed
- **architect 3.** The integrator is a script, the desk clock goes, and the architect is off the path. The CI and the lab return remain single.
- **goreda 4.** The desk becomes a duty and the architect holds no gate. The macOS compiler is named as the one serial resource and gets a lock and a queue (D4).
- **in2 4.** A backup receiver and operator can take over, and the queue and receipts can be rebuilt from the durable record (D4). If the Mac is unavailable, preparation continues.
- **1ns 3.** A stalled runner blocks only its own card, and another writer can run the check (D4). No backup is named for the return leg or the Mac queue.

### C4 - steps from work to the owner's Mac (owner touches)
- **architect 4.** Five steps with one owner touch, or six while there is no lab write path.
- **goreda 3.** Seven steps with one owner touch. Step 6 is a machine.
- **in2 5.** Four steps with one owner touch. Each step bundles several actions, but each still has one proof.
- **1ns 3.** Seven steps with one owner touch.

### C5 - owner time required per day
- **architect 3.** One run plus a bundle, but the owner keeps relaying lab files until gate 2 is given.
- **goreda 4.** One run per batch and no relay (D3, D7).
- **in2 4.** One operation plus per-card acceptance. It measures owner minutes and refuses to scale if they rise (D6, D10).
- **1ns 3.** One command plus the test, but the owner relay continues during the parallel week (D9).

### C6 - cost within the zero-cost CI budget
Fact used: GitHub offers protected branches on private repositories only on paid plans (docs.github.com, "Managing a branch protection rule").
- **architect 4.** No paid service. Branch protection carries a free fallback (merge gate plus nightly ref audit). Codemagic capacity is unmeasured.
- **goreda 2.** D8.2 offers "the smallest paid option" for the compile, against the owner's never-paid rule. D8.1 treats branch protection on private repos as "one setting", which is a paid feature on Free.
- **in2 3.** "ücretli CI açma" is stated (D8). But D8 also makes branch protection a precondition ("kurulamıyorsa yeni yazım yolunu açma"), and that may be paid.
- **1ns 4.** No paid CI, no new access and no new account (D8). Branch protection is named as a gate but is not a precondition of the start path.

### C7 - size of the record it produces
- **architect 4.** Deletes the inbox and hand-kept REACH, LAB-BOARD and STATE in favour of generated files.
- **goreda 4.** Has the largest deletion list, but adds a ledger and receipt coverage. D10 admits the risk and makes the record's fall a condition for week 3.
- **in2 4.** One status sequence and one receipt per card (D10).
- **1ns 3.** Keeps return, mirror, ops-green, merge and acceptance as five separate fields (D6). They are rigorous but a larger record.

## Notes for the plan, not scores
- Core shared by all four: the measure, no owner relay, path lanes with leases, first compile off the Mac, generated counts, no desk clock, the architect off the path, a single record branch.
- Open facts that decide the splits, each measured before anything depends on it:
  - (1) where the macOS compile runs at zero cost;
  - (2) whether a lab return can be pulled by the writer (1ns) rather than pushed by the lab (goreda);
  - (3) what share of gorav compiles without Apple frameworks;
  - (4) the owner's GitHub plan.
- No design addresses gorav PLAN content (M1 0/61). The plan must name the first M1 row it will carry to owner-tested.
