# implement-a-gate-must-not-report-against-a-ref-it-cannot-resolve - the 495 was not reproducible, and this is what was there instead

Cut 2026-12-25 14:37 +03. A desk card: the two gates it is about are bridge tooling, the card is worked on the
bridge, and it has no lab queue because it has no lab.

## What this card replaces, and why

An earlier card this afternoon asked for a triage of `PACKET_BASE_RED files=361 violations=360` and
`PACKET_NO_BASE_BYTES_RED files=2125 violations=135`. **That premise is withdrawn.** The numbers came from one
desk run and nobody can find them again:

- The invocation was `python3 tools/check-packet-carries-base.py` and
  `python3 tools/check-packet-no-base-bytes.py`, both with no arguments, in a working clone at `d800f3bb`.
- In that clone `git rev-parse origin/main` does not resolve at all, so the range the gates diff against was not a
  base - there was nothing to be behind or ahead of.
- On any tree whose `origin/main` resolves and whose cut in hand holds no packet, both gates print
  `PACKET_BASE_OK files=0 violations=0 (no cut directory this tree adds or changes)` and
  `PACKET_NO_BASE_BYTES_NOTHING files=0 no packet file in the cut in hand, so this gate did not run`. The croupier's
  `files=0` and `files=9` readings are that state, and they are right.

So there are not 495 violations waiting to be triaged, and asking anyone to triage them would send them looking for
a number that does not exist on any ref.

## The observable defect that is reproducible

Both gates take their scope from `git diff origin/main...HEAD`. When that ref is stale or missing, the range is the
whole history and the gates report the historical corpus as violations. Measured on one tree, changing nothing but
the ref:

```
origin/main at the tip            PACKET_BASE_OK files=0 violations=0
origin/main 4 commits behind      PACKET_BASE_OK files=0 violations=0
origin/main at the root commit    PACKET_BASE_RED files=839 violations=829
                                  PACKET_NO_BASE_BYTES_RED files=5424 violations=416
```

A gate whose number depends on how fresh a local ref happens to be is a gate whose red and whose green both mean
nothing: the same tree is green, then red, then green again without one packet changing. This is the day's rule in
its own clothes - a green about a narrower scope is not a green, and a red about the wrong scope is not a red.

## The change

Both gates must refuse to report when their base does not resolve, in the shape the rest of the tree already uses:

- if `origin/main` does not resolve, print `..._NO_BASE origin/main does not resolve, so this run cannot say what
  the cut in hand is` and exit 2 - not 0, and not a violation count;
- if it resolves but the range is wider than the push path would ever produce, print the range it used on the
  verdict line, the way `PLACED_OK ... (ref origin/main)` already does.

The rule to carry: a gate that cannot name its base has not measured anything, and printing a number is the one
thing it must not do.

## Acceptance

Green means: on a tree with no `origin/main`, both gates exit 2 with `..._NO_BASE` and print no violation count; on a
tree with a fresh `origin/main`, both print the pass line with `files=N` and the ref they used; and the pass line
carries the ref in every case, so a reader can tell which base produced the number.

## NOT_RUN

- No lab: this is bridge tooling, and the desk is the only seat that can run it.
- The historical corpus is not repaired by this card; the card is about the base the gates measure against.

## Return

A patch to the two gates, the four lines above reproduced before and after, and one row in
`docs/bridge/BRIDGE-LOG.md` that records the withdrawn number and the measurement that replaced it.
