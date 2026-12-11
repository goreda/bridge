# PHASE 2 and PHASE 3 - the sealed designs (lab brief)

What this file is: the block text the labs write their system designs against, copied from block `dia-20261211-0300` as amended by `dia-20261211-0300-amend`, with no account, budget, usage or quota figure and no credential in it. It is the only thing the labs receive from goreda for this phase. No design text is in it and no design is paraphrased in it.

Read with: `review/EVIDENCE-REPORT.md` in this repository (the figure-free copy of the evidence report, phase 1). Its last section, "correction 03:15", corrects six statements in the report itself, including two objections that are withdrawn; read the corrections before relying on any figure in the body.

The seal, as the block sets it (block `dia-20261211-0315` D): each lab attaches its design to its message to the owner, which is the current return path. The owner forwards the lab designs unchanged only after goreda's design and the architect's design are committed in `goreda/instinct docs/review/`. No designer reads another's design before all four are deposited, and no design text crosses to this repository until the fourth is in.

What was withdrawn from `0300` before you read it (block `dia-20261211-0300-amend`): PURPOSE line 2, the whole "DURING THE REVIEW" section, and PRE-FLIGHT item 3's freeze sentence. The amend's A says the review is an isolated side track that changes nothing in the running system, and the running system keeps its current rules and blocks throughout.

---

PHASE 2 - four sealed designs
Each of goreda, in2, 1ns and the architect writes a SYSTEM DESIGN from the evidence report plus any source they read themselves.
- Labs: deposit through the current return path.
- Sealed: no designer reads another's design before all four are deposited. goreda deposits its design before receiving the labs'. The architect writes after the evidence report and before seeing any lab design.
- Same template for all:
  D1 The problem in one paragraph, with the three facts it rests on.
  D2 Roles: where each instinct (goreda, in2, 1ns), its workers, the architect and the owner sit, and why, from evidence of what each does best and worst. Include the designer's own role and own failures.
  D3 The path from a unit of work to the owner's Mac: steps, who acts, and what proves each step. Count the steps.
  D4 How at least 60 workers run in parallel without collisions (ownership, queues, leases), and how no single point stops the line.
  D5 Each failure class in R3 mapped to the mechanism that closes it. Mark each mechanism code or text, and justify every text one.
  D6 The measure the system optimises and how it is read daily.
  D7 What is deleted from today's system.
  D8 Gates needing the owner's word (accounts, access, money, branch protection), each with a ready solution.
  D9 Migration from today without stopping deliveries.
  D10 The strongest objection to this design, and the answer to it.

PHASE 3 - scoring (the efficiency democracy)
Every designer scores all four designs, its own included. Each score is 0-5 and carries its evidence. Criteria:
  C1 Expected owner-tested changes per day.
  C2 Failure classes closed by code.
  C3 Single points removed.
  C4 Steps from work to the owner's Mac.
  C5 Owner time required per day.
  C6 Cost within the review's zero-cost CI budget (no paid CI).
  C7 Size of the record it produces.
The owner and the architect build the plan from the four designs and the scores. The plan names which design each part came from.
