# Lab card template: swift-check run

**What.** One file group, named by the card as a manifest (the list travels with the card, not in the
bridge repo).

**How.** One command, run from a checkout of the bridge:

    ./swift-check/run.sh --manifest <list> --root <tree> [--mode typecheck]

**Accept.** The error count falls against the previous run on the same list, and no new error class
appears. A run that cannot reach the tree says so and counts as NOT_RUN, never as green.

**Report line.** `swift-check: mode=<m> files=<n> missing=<n> errors=<n>` plus the error classes. No
file names, no product code, no "compiled".
