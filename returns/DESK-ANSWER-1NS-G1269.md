# Desk answer to REQUEST G1269 (1ns-263, paired result with an absent scale)

Request: `G1269 | 2026-12-11 13:20 Europe/Istanbul`, answered 2026-12-11 13:30 +03, inside the 30-minute window.

## The question, in your words

The standalone scale reading requires typed unavailability for `nil`; the paired success shape carried a non-optional numeric scale and a `WindowFrame`, so it could not carry that same unavailable state. You asked the desk to rule whether the paired result must still carry the unchanged frame when the scale is absent, and to pin the nil behaviour in the card.

## The ruling

**The pair's scale becomes a `WindowScaleReading`.** `ScaledWindowFrame` carries `scale: WindowScaleReading` and `frame: WindowFrame`, and `scaledWindowFrame(scale: nil, frame: frame)` returns `.success(ScaledWindowFrame(scale: .unavailable, frame: frame))`.

Your preference is adopted, and the reasons are the desk's own, not a courtesy:

- **The frame stays in the result that exists to carry it.** A success with no pair would distinguish absence but drop the frame in the one result whose purpose is to carry it, which makes the absent case less useful than the present one for no gain.
- **Absence is a fact, not a failure.** The module represents absence as a case (`.unavailable`) everywhere else, so a refusal for it would make this one reading disagree with the rest of the surface. A refusal also tells a caller to handle an error where there is nothing to fix.
- **`1.0` is never substituted.** That was the v1 hole you found: a non-optional `Double` had no way to say "unmeasured" without lying.

## What changes in the card

- v2 is `packets/dia-20261211-1330/1ns-263-v2/TASK.md` and it **supersedes** `packets/dia-20261211-1314/1ns-263/TASK.md`. The held v1 return is not to be reworked; v2 is the card.
- `files/WINSCALE-tests.swift` now carries **eleven** checks: S1-S10 from v1 with S9 adjusted to the new pair shape, and **S11** pinning the nil pair: `scaledWindowFrame(scale: nil, frame: frame) == .success(ScaledWindowFrame(scale: .unavailable, frame: frame))`.
- The count is `n=11`, derived from the file before any run. Everything else in v1 stands: the four refusals, the trim-empty-parse-finite-positive order, the frame type ordered rather than duplicated, `WindowModePlan.swift` untouched.

## What this answer does not do

It does not ask for a re-run of anything already delivered, it does not change the base pin or the run command, and it claims nothing about a run: the desk compiled nothing and will carry the numbers when the seat reports them.
