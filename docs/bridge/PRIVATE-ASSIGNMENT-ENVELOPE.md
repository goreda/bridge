# The private assignment: what a private card's second half carries

A card whose coordinates are private is two parts, and a dispatch needs both. The public half is the packet in
`packets/`: the question, the shape of a return, the acceptance, and the tooling a lab uses to check its own capture. The
private assignment is the envelope: everything that would describe the private tree if it were published.

Rule 28 already says a card is dispatched when the private assignment has been sent and acknowledged, not when a row says
so. This file says what that assignment has to contain, so that "sent" means something a reader can check.

## What the envelope carries

1. The exact base: the repository, the commit, and the subtree inside it when the tree is vendored. This is the only place
   the base is written down for a withheld card; the public half says only that the base travels here.
2. The real names. If the change turns on markers, branches, job or step names, or the names of the states a run can be in,
   those names are here and nowhere else.
3. What the artifact does today, in enough detail to make the change: the control flow the change sits in, the branches it
   has to keep, and the behaviour that must not move.
4. The file and the lines the change touches.
5. The public half's identity: the packet pin and the `MANIFEST.tsv` sha256 of the packet it belongs to, so the two halves
   are bound to each other and a re-cut of one is visible against the other.

## What the envelope must not be

It is not a second SPEC. It does not restate the acceptance, and it does not carry the packet's own tooling. It is the
coordinate half of one card.

## Who produces it, and who checks what

- The **desk** assembles and sends the envelope with the packet. The desk cuts the packet, so the desk is the only seat
  that holds the base and the names.
- The **intake seat** clears the public half before any send: the packet's shape, its manifest, its own wrapper, and that
  the public half does not describe the private artifact's inside - control flow, branch distinctions, or the names it
  prints, in the SPEC or in any file the packet carries.
- The **lab** acknowledges the envelope and works from it; its return names the envelope's base, so a return can be read
  against the half that asked for it.

## Why the boundary is drawn here

On 2026-12-23 one card came back three times for the same class of failure. The first return was the SPEC describing the
workflow's control flow. The second was the same card with the SPEC trimmed and the names still in its checker, mutator, arm
list, claim fields and three fixtures - the gate read the SPEC and passed it. The lesson is in the shape of this file: the
public half is measured as a whole, and anything that would describe the private tree lives in the envelope or nowhere.
