# gorav path map, from the desk's cards

Written 2026-12-11 for an architect block and corrected the same morning against the ops seat's verification of the delivery
tree. This file states what the desk knows about reach, and which cards prove nothing about a call site. The paths, line
numbers and commands behind every line here are in the private record; nothing in this file locates code.

## The governing finding, corrected

**The log channel exists. No module emits its own line.** The core module carries the sink and prints on open, decode and
present; the shell prints its own two lines. The desk first read a snapshot that did not contain the core at all and concluded
there was no channel - a conclusion wrong in its scope, and the correction is the ops seat's.

The true statement: no module emits a line of its own, so the product definition's third condition is unmet today, but not
because there is no channel. What is missing is a line from the module's own code path, and a sink decision each module has to
make against the existing channel rather than inventing a second mechanism.

Capture is established - the direct log is a dup of stdout and stderr set up before the shell runs, in-process. One condition
follows for every card: a line must sit on the playback path, **never in a static initializer**, because anything printed
before capture starts is not captured.

## Rows

| module (return) | row | call site | line of its own | what proves it |
| --- | --- | --- | --- | --- |
| the subtitles module, whole | all seventeen subtitle rows | **reachable**: the shell depends on it and the shell is linked into the gor process | **none of its own**: no print, no os_log, no logger, no use of the existing sink | the four rows' source column and a grep over the module, verified by the ops seat |
| in2-174 | LAUNCH-sub-visibility | **reachable through the shell**, but the card proves no call site: its scope note puts the wiring outside its two-file limit | none | its return's scope note and NOT_RUN line |
| in2-170 v3 | PROP-sub-start | **reachable through the shell**; its NOT_RUN line names the wiring as outside the card's two-file limit | none | its return |
| 1ns-228 | CONF-global-sub-color | **no product caller for this row yet** | none | its return's row file, call-site sentence |
| 1ns-229 | CONF-global-sub-border-color | **no product caller for this row yet**, same sentence | none | its return's row file |
| 1ns-224 v2 | CONF-global-sub-font-size | **does not exist yet**: the card proposes an additive line beside an existing launch argument, and the line moved seven lines from where the card said | none | its return and call-site diff |
| 1ns-225 | CONF-global-sub-ass-override | **the card is defective against the tree, not merely unverified**: its app-side target does not exist in the delivery tree at all. Re-cut before it returns to the queue | none | the ops seat's verification; the card's own diff file |
| the presenter module, whole | the video rows | **reachable** (the shell builds it), and it builds a heartbeat line that nothing calls | none of its own | a grep over the module, verified by the ops seat |

## What these rows do not prove, and the desk will not dress up

- Every line number behind these rows is either card-stated or ops-verified, and the private record says which. The desk holds
  no gor tree, so it verifies neither.
- A card whose call-site diff is NOT_RUN on macOS cannot prove a playback-path reach. The two that come closest propose a diff
  rather than report an existing caller, and one of them targets a path that does not exist.
- "Reachable" is about the module being loaded in the gor process, not about a row being exercised. Every one of the six rows
  has a green counted run; that says the code does what the card says, not that the owner's playback runs it.

## What follows for the desk's card flow

A module with no reach gets its gor caller card before any further card on it, and the subtler rule applies to the rest: **a
module may not add a second log mechanism beside the one that exists.** So the caller cards are 1ns-252 (the subtitles module,
cut, with the static-initializer condition added) and 1ns-253 (the presenter module, cut, with its sink stated as a decision the
return must make rather than a print invented beside the existing channel). New subtitle rows wait for 1ns-252 to return; new
video rows wait for 1ns-253. 1ns-225 is marked defective and comes back only as a re-cut against the delivery branch.

## Every absence claim here carries its command, in the private record

Each "none" in the table above was produced by a named command whose output is recorded privately: no log string anywhere in
the snapshot, no print or logger in the module, the module's file count, the snapshot's missing core, the two absence greps,
and the one occurrence of the heartbeat producer with no caller. The counts and the commands are the evidence; they are not
reproduced here, because they are coordinates.
