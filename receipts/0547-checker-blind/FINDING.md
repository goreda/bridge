# Finding: the 0547 checker reads the CLAIM, never the CHECK results

Card: implement-an-unparseable-link-is-refused-rather-than-handed-on (pin 60a082ce35421cebd068c3a808d3bcd8aa7dae39).
Checker: `packets/dia-20261224-0547/implement-an-unparseable-link-is-refused-rather-than-handed-on/files/check.py`
(1,781 B, sha256 b3beb0c3f542471a1734dfecb4b4b1587167777d99acdcaefd54b3a840d495e9).

## What was measured

A synthetic two-arm log was split into the two captures the run will produce and each was handed to
`check.py` unchanged.

- base arm: `CHECK name=the-parse-refusal-is-the-answer result=FAIL reason=handed-on-as-direct-remote`,
  the other four checks PASS, `ARM base rc=1`.
- patched arm: the same five checks all PASS, `ARM patched rc=0`.

`check.py` exited 0 on both captures.

## Why

`check.py` reads two things: the single `CLAIM` line (it requires `refusal=unparseable`,
`kept=direct-remote,stream-bridge,empty`, `public-surface=unchanged`) and the structure of the capture
(one `EVIDENCE` whose `n` equals the number of `CHECK` lines, unique check names, each field carried
once). It never reads the `result=` field of any `CHECK` line.

So the shape gate and the verdict are two different things. A capture in which the behaviour under test
is still broken passes the checker, as long as the CLAIM says the right words. The red/green difference
lives in `result=` and in the arm's `rc`, both of which the checker ignores.

## Consequence for acceptance

The seat's verdict is three conditions, not two:

1. the patched capture passes `check.py`;
2. the differential: `the-parse-refusal-is-the-answer` is FAIL on the base capture and PASS on the
   patched capture;
3. the base arm's `rc` is non-zero.

An acceptance that stops at (1) reads a red arm as green.

## Not fixed here

`check.py` is the card's own checker; changing it changes the card. This is recorded as a finding
against it, not as a repair.

## Reproduce

    python3 split-arms.py run.log cap-base.txt cap-patched.txt
    python3 check.py cap-base.txt      # exits 0 even when the behaviour is still broken
    python3 check.py cap-patched.txt

`split-arms.py` (2,330 B, sha256 8a1522d561517a0704bd36cdfb5f6757c2aac722b57d00539b9df3809910fac5)
is in the same directory as this file.
