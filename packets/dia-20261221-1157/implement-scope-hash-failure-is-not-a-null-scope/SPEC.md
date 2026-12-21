# implement-scope-hash-failure-is-not-a-null-scope

Project: middots. Kind: change.
Base: middots 6db9794

The bytes this card names are the lane snapshot on the bridge at `snapshots/middots-lane1-6db9794`, which is middots main `39e0dd75`
plus the lane's own change; the file the card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, and the patch must apply to exactly those bytes.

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
| any symbol naming a digest failure | `scopeFailure` appears zero times |

A failed digest is cached as a null scope: `:76` writes `{ token: t, hash: null }`, so `:72` answers that null for the same token
for the life of the page, and `:77` returns the same null a missing token returns at `:71`. `recPut` then treats it as "no verified
profile" at `:99` and returns without setting `recBroken`, so the unconfirmed-edit recovery copy that Contract C(c) requires is
dropped and nothing reports it. Two different facts - there is no token, and the digest threw - are one answer.

The scan scope, named: `sync.js` whole, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, searched for the token guard (1), the cache lookup (1), the digest
(1), the success cache (1), the catch (1), the one caller (1) and any symbol naming a digest failure (0). Nothing else was searched.

## What the change must do

One behaviour, measured by six checks on the patched bytes and four on the pinned baseline: a digest failure answers as a failure
and is not remembered as a scope, a missing token still answers null, a successful digest is still cached, and the recovery copy
that cannot be kept is reported rather than dropped silently.

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh` on the pinned bytes: four checks on the baseline, six on
the candidate, one green fixture and one red arm that must fail on `failure-is-not-cached`. The module is a browser module
(`localStorage`, `indexedDB`, `crypto.subtle`), so no import is attempted here: the lab's own tests are the runtime evidence.

## What it must not break

`read`, `write`, `recDb`, `recTx`, `recAll`, `recPut`'s write path, `contentHash`, `recoveryChanged`, `confirmRecovery`,
`recoveryStatus`, the `REC_MAX`/`REC_BYTES` limits, and the legacy-record rule at `:66-67` (a record without a scope stays stored,
untouched). The success cache's shape (`{ token, hash }`) stays as it is.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-scope-hash-failure-is-not-a-null-scope.patch`, applicable to the pinned `sync.js`, carrying
the acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
