# 1ns-317 - the HUD golden exercises none of the typed-cell readings it is supposed to mirror

Block dia-20261212-1454. Size M1. Base: `goreda/gorav` main as read 2026-12-12 14:53 -
`Sources/GorAVPlaybackCore/HUDStateModel.swift` **766 lines** (40,630 B; 766 newlines, ends with one), `Sources/hud-state-tests/hud-vectors.json`
**53,333 B** (1,230 newlines, no trailing newline - 1,231 lines) (the extractor appends one newline, so no file digest is claimed).

Provenance: the `.optNum` condition that was carried in `INBOX-1NS.md` against `1ns-310`. That condition had
no referent (`383` appears in no artifact) and did not belong to that card, which is accepted on its own
measurement (`FINAL pass=19 fail=0`). This card is the measurable thing the condition was reaching for.

## Measured at the cut

`HUDStateModel.AnyValue` (**:122-127**) has four cases: `bool`, `num`, `optNum`, `str`. The model uses them
**41 times** for `optNum` (plus the declaration at :126 = 42 occurrences), 28 for `num`, 27 for `bool`, 4 for
`str`.

The golden - `hud-vectors.json`, the file the whole HUD witness replays - mentions **`optNum` zero times**.
Its eight vectors (`V1-all-sections-hdr` ... `V8-waiting-and-disabled`) exercise sections, guards, folds,
grain expiry, SDR modes, bright variants and waiting states; none of them distinguishes an optional numeric
reading from a plain one.

**So a family of 41 typed readings has no vector at all, and the suite is green about it because nothing
touches it.** That is the same shape as a check that cannot go red: silence, not agreement.

## The measurement that turns red to green

A checker over the golden, not over the model:

1. enumerate the typed-cell families the model declares in `AnyValue` (four today);
2. for each, require at least one vector whose steps and expectations can only pass if that family is
   exercised - a vector that carries a value the plain `num` case cannot represent, or an absent value the
   plain case cannot express;
3. print one line per family: `family=<name> vectors=<n>`.

**Today `family=optNum vectors=0`, and the checker exits non-zero.** After the work every family reports at
least one vector and the checker exits 0.

## The constraint that makes this honest

The vectors are **derived from the Lua**, not written by hand: `hud-vectors.json` declares on its own line 2
that it is `photon-hud.lua` sha256 `2752d3b0...` (905 lines), and on line 3 that every `expect.osd` is that
script's own `print("gor-osd:...")` output. **A vector invented to satisfy the checker would break the
golden's own provenance.** So a new vector must be re-derived with the harness the tree carries
(`Sources/hud-state-tests/lua-harness.lua`) against the declared script, and the return states the command
and the script's digest.

If the declared script cannot produce a case that distinguishes an optional numeric reading from a plain one,
**say so with the script's own line** and the card stops there: that is a finding about the golden, not a
reason to hand-write a vector.

## Acceptance, in one line

The checker prints one line per typed-cell family, every family shows at least one vector, and the new
vectors are re-derived from the declared Lua with the command and digest recorded.

## Base red first

At the base the checker does not exist; the desk's own count is the red: 41 `optNum` uses, 0 `optNum`
references in the golden. The lab's base log shows `family=optNum vectors=0` and a non-zero exit before any
vector is added.

## NOT_RUN

- **`photon-hud.lua` at 905 lines / `2752d3b0` was not opened by the desk** (HTTP 403 rate limit at the
  cut). Re-deriving the vectors is the lab's step and needs that file; the card does not claim it was read.
- **macOS: not claimed and not needed.** The checker and the vectors are Foundation-only.
