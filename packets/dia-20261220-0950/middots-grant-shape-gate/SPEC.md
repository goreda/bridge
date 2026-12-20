# middots-grant-shape-gate

Project: middots. Kind: guard.

One claim: a grant token is accepted only as `wg1.` plus 43 base64url characters (`service/src/magic-link-routes.mjs:186`
at the request boundary, `:219` inside the reader), the registry digest is keyed over the part after the prefix (`:220`),
and a malformed grant is refused before the registry is read.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The seam

- `service/src/magic-link-routes.mjs:186` - the shape test on `body.grant` at the request boundary.
- `service/src/magic-link-routes.mjs:219` - the same shape test inside `readGrant`, before anything is keyed.
- `service/src/magic-link-routes.mjs:220` - `keyedDigest(env.AUTH_INDEX_SECRET,'session-v1',token.slice(4))`, the digest
  over the part after the prefix.

## Why it can be wrong today

The grant is the only thing that carries a one-use wipe or e-mail-change link, and its registry key is derived from the
token itself. A shape test that loosened - a length range instead of exactly 43, a prefix not pinned - would let a
truncated or padded grant through to the registry, where it would be looked up under a key that cannot exist, and the
caller would see an expired link rather than a malformed one. A digest taken over the whole token instead of the part
after the prefix would miss every real grant while looking correct in review.

## Scope, stated

The checker reads the route module as text and matches the two shape tests, the digest expression, the order of the
refusal against the registry read inside `readGrant`, and the number of `readGrant` call sites. It does not execute the
worker, does not reach a registry, and does not measure what a grant authorises once accepted.

## Acceptance (python3 only; no node, no worker runtime, no Swift, no git)

- Green: `CHECKS middots-grant-shape-gate checks=5 pass=5 fail=0` and `RECEIPT middots-grant-shape-gate cases=4 pass=4 fail=0`, exit 0.
- Red: the quantifier widened in a copy that is green first (`{43}` -> `{4,}`) -> `CHECK body_grant_shape_test FAIL`,
  `CHECK readgrant_shape_test FAIL`, `CHECKS middots-grant-shape-gate checks=5 pass=3 fail=2`, exit 1.
- The count base is the named checks, not files: five counted checks, each one construct in the module, plus the source-presence line above them.
- The red arm starts from a green copy: the snapshot is green, so the copy it moves one thing in is that same tree
  copied whole.
- `run.sh <tree>` prints one `CASE <n> name=<name> result=<PASS|FAIL>` line per case, every checker line above it, and
  the closing `RECEIPT` line; it exits 2 with a usage line when the tree argument is missing.

## Limits

- The checker reads text: it proves the tests are written in those two places and in that order, not that a malformed
  grant is refused at runtime.
- It counts `readGrant` call sites; a new entry point that reads the registry directly would not be seen as a violation
  of the shape test unless it also used the reader.
- It says nothing about what a grant authorises, its one-use property, or the store behind the registry.
