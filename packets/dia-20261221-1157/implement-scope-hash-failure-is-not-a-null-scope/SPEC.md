# implement-scope-hash-failure-is-not-a-null-scope

Project: middots. Kind: change.
Base: middots 6db9794

The base is middots main `39e0dd75` **with the lane commit `6db9794` on top**, not main alone: the card is cut against the lane
snapshot on the bridge at `snapshots/middots-lane1-6db9794`. The file the card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, and the patch
must apply to exactly those bytes.

**Which landed card this completes.** None. The 1121 card `implement-share-revocation-is-a-named-state` changed the share
revocation surface; this card changes the recovery-scope digest at `sync.js:69-78` and the one caller that reads it at `:96-99`.

**Scope: this patch touches `sync.js` only.**

**The ask, from the desk's read of the lane snapshot `sync.js` (2026-12-21 11:57 +0300).**

| what | where |
| --- | --- |
| no token, one answer | `:71` `if (!t) return null;` |
| the cache lookup | `:72` `if (scopeHashCache.token === t) return scopeHashCache.hash;` |
| the digest | `:74` `crypto.subtle.digest('SHA-256', ...)` |
| the success cache | `:75` `scopeHashCache = { token: t, hash: [...] }` |
| the digest failure | `:76` `catch { scopeHashCache = { token: t, hash: null }; }` |
| the answer | `:77` `return scopeHashCache.hash;` |
| the one caller | `:98-99` `const scope = await profileScope(); if (!scope) return;` |
| any symbol naming a digest failure | `failed` appears zero times inside `profileScope` |

A failed digest is cached as a null scope: `:76` writes `{ token: t, hash: null }`, so `:72` answers that null for the same token
for the life of the page, and `:77` returns the same null a missing token returns at `:71`. `recPut` then treats it as "no verified
profile" at `:99` and returns without setting `recBroken`, so the unconfirmed-edit recovery copy that Contract C(c) requires is
dropped and nothing reports it. Two different facts - there is no token, and the digest threw - are one answer, and the function's
only way to answer is a bare value that cannot carry which one it is.

The scan scope, named: `sync.js` whole, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, searched for the token guard (1), the cache lookup (1), the
digest (1), the success cache (1), the catch (1), the one caller (1) and any symbol naming a digest failure (0). Nothing else was
searched.

## What the change must do

One behaviour: a digest failure answers as **that call's own failure**, and nothing about it is remembered.

Twelve checks measure the patched bytes - six read the source, six run the extracted functions against a stubbed digest - and
four measure the pinned baseline. The six source checks: no module-level failure flag; the catch touches no cache; the failure
answer carries no copy of the token; a successful digest still fills the cache in the same shape; the recovery copy that cannot be
kept sets `recBroken`; the four other callers take only `scope`. The five run checks: the call whose digest failed answers its own failure while a second call is in flight
(`failure-is-reported-for-that-call`); the overlapping call that succeeded still answers its own hash
(`success-is-not-reported-as-a-failure`); no token still answers no scope and is not a failure (`no-token-is-not-a-failure`); a
failure from an earlier call is not the next call's result (`sequential-calls-have-their-own-result`); a second call for the same
token answers from the cache and runs no second digest (`success-answers-from-the-cache`); a caller other than `recPut` runs with a digest that fails and does not move the
recovery-broken flag (`other-callers-do-not-read-the-failure`).

**The answer must be local to the call.** No module-level flag holds a digest result: the outcome travels in `profileScope`'s return
value, so two overlapping calls cannot read each other's state.

**The red arms, and what each is evidence of.**

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `broken` | text | `failure-is-not-cached` |
| `confirm-recovery-reads-the-failure` | behaviour | `other-callers-do-not-read-the-failure` |

The `broken` arm is caught by a check that reads the catch block, so it is a text arm and is named one: it shows the cache check
is wired, not that a caller sees anything. The second arm is the mutant that matters for this card's second promise - it adds
`const again = await profileScope(); if (again.failed) recBroken = true;` inside `confirmRecovery` while leaving the required
`const { scope } = ...` line in place, so the structural check stays green and only the runtime check sees it. That is why the
runtime check exists: `other-callers-take-only-the-scope` is a structural guard, and the behaviour it stands for is measured by
running `confirmRecovery` with a failing digest and watching the recovery-broken flag.

**Five callers, and only one of them reads `failed`.** `profileScope` is called at `:98` (`recPut`), `:124` (`confirmRecovery`),
`:149` (`recoveryStatus`), `:160` (`recoveryAcknowledge`) and `:626` (`recoveryRecordsScoped`). Its answer changes shape from a bare
value to `{ scope, failed }`, so all five call sites are touched: `recPut` takes `{ scope, failed }` because it is the caller that has
to report a copy it could not keep, and the other four take `const { scope } = await profileScope();` and nothing else - their
behaviour is byte for byte what it was.

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh`, which runs `node files/check.mjs` - four checks on the
pinned baseline, twelve on the candidate, one green fixture, and the red arms below - each must fail exactly one check. The runtime checks extract `profileScope` from the candidate bytes and drive it with a stubbed
`token()` and a stubbed `crypto.subtle.digest`, so the overlap is real and the network is not involved. No browser module is
imported: `localStorage`, `indexedDB` and `window` are not touched by the checks. The lab's own tests are the runtime evidence for
the rest of the file.

## What it must not break

`read`, `write`, `recDb`, `recTx`, `recAll`, `recPut`'s write path, `contentHash`, `recoveryChanged`, `confirmRecovery`,
`recoveryStatus`, the `REC_MAX`/`REC_BYTES` limits, and the legacy-record rule at `:66-67` (a record without a scope stays stored,
untouched). The success cache's shape (`{ token, hash }`) stays as it is.

**The digest itself does not change.** This card is only "report the digest failure and do not cache it": the algorithm and its
input at `:74` (`crypto.subtle.digest('SHA-256', ...)` over `'middots-recovery-scope:' + t`) stay byte for byte, the hex encoding at
`:75` stays, and the scope distinction built on that hash - the `scope` field a record carries at `:100` and the `r.scope === scope`
test at `:131` - does not move.

**The failure answer is not a place to keep the token.** It carries no `token` field: the card is about reporting a failure, not
about storing the secret the digest was computed from.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-scope-hash-failure-is-not-a-null-scope.patch`, applicable to the pinned `sync.js`, carrying
the acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
