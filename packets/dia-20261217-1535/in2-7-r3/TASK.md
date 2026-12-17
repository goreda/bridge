# in2-7-r3: print the four things the return left out

Report-only. Same bytes as in2-7 r2 (`packets/dia-20261216-0635/in2-7-demuxer-policy-closure-r2/`), byte-identical, shas in
the README beside this card. Nothing in the packet changed, and this card asks for no change to the policy, the vectors or the
packet.

Base: gorav `935c5c1a` (source bytes unchanged at the tip `dc5a15bb`, whose only delta is `STATE.md`).
Return: the lab's channel under the dated identity `returns/in2-7-r3/`, never `returns/in2-7/`.
Claim time: the lab writes it in its first line.

## What H-0982 said, and what it did not

It said: the unchanged packet build and smoke run both exited 0; a separate scratch runner passed six card vectors covering
eight policy evaluations, exit 0; refusal strings were checked verbatim; Swift 6.0.3; NOT_RUN for real media, FFmpeg, stream
selection, host/HUD, macOS and owner tests.

It did not print any of the four things the card's "Done means" names. This card asks for those four and nothing else.

## The four items

1. **One line per vector.** The runner prints one line per vector; report those lines verbatim, each tagged with the card's
   vector number (1, 2, 3, 4, 5-admit, 5-refuse, 6). If the runner prints one line per evaluation rather than per vector, say
   so and print them in order.
2. **The trailer, exactly as the card writes it:** `ADMISSION pass=<n> fail=<n>`, with the numbers filled in.
3. **Every refusal case's rule string, verbatim.** Vectors 3, 5-refuse and 6. Print the string itself, not a statement that it
   was checked. If a printed string differs from what the policy source says, report the difference rather than matching an
   expectation.
4. **`swift --version` output, verbatim**, and the `swift build` exit status as a number.

## Done means

All four present in the return, each labelled EXECUTED or NOT_RUN. A summary that says the checks passed without printing
them does not satisfy this card - that is the whole reason it exists.

## Out of scope

No product edits, no new vectors, no packet changes, no fixes to the policy. Printing and reporting only.
