# implement-logo-cache-read-reports-which-state-it-is-in

Project: middots. Kind: change.
Base: middots 92beefc85b

**Which landed card this completes.** None of the landed read/safety cards: 0334 `share-ops.js`, 0402 `release-watch.js`, 0417
`admin-mailing.js`, 0445 `ui-presets.js`, 0520 `pieces.js`, 0531 `sync-recovery.js`, 0616 `admin-shared.js`, 0701 `bridge.js`,
0746 `admin-code.js`. This card changes `logo-library.js` and nothing else.

**Scope: this patch touches `logo-library.js` only.**

**The ask, from the desk's read of middots main `92beefc85b` (10:48 +0300).** The cached home logo is read once at module load:

| what | where |
| --- | --- |
| the read | `:80` `const value = localStorage.getItem(HOME_LOGO_CACHE_KEY);` inside the `try` at `:79` |
| only two values accepted | `:81` `return value === 'main' || value === 'beta' ? value : null;` |
| the swallow | `:82` `catch { return null; }` |
| the consumer | `:84` `homeLogo: cachedHomeLogo ?? 'main'` and `:85` `let ready = cachedHomeLogo !== null;` |
| the write | `:92` `try { localStorage.setItem(...) } catch { /* Optional public cache. */ }` |
| any symbol naming the state | `cacheState` appears zero times |

Three different states therefore leave the same value behind: nothing stored, storage threw, and a stored value that is neither
`main` nor `beta`. The reader gets `main` and a library that reports itself not ready, which is the fresh-install answer. And because
`:92` swallows the write, an owner who chose `beta` on a device whose storage refuses the write is silently back on `main` at the
next load, with nothing anywhere saying so.

The scan scope, named: `logo-library.js` whole, 909 lines at `92beefc85b` (sha256
`2e91c7f99576cbf6f861d22644fd5623d8ae53fa2555e6b44a6cb92c3bff5d4b`), searched for reads of the cache key (1), writes (1),
and any symbol that names the state (0). Nothing else was searched.

## What the change must do

Three required behaviours, measured by a five-case witness:
1. an unreadable cache is reported as unreadable, not as absent;
2. an absent cache keeps today's behaviour exactly: `main` rendered, library not ready;
3. a stored value that is neither `main` nor `beta` is reported as invalid, and a failed write is reported as a failed write.

The five cases: `getItem` throws; it returns `null`; it returns `main`; it returns a value that is neither; `setItem` throws.

The report states, per behaviour, the case count that measured it.

## How the three layers are separated

A source fact is the table above, which both sides can check. The lab's own run is the five-case witness in its own box with node, no
install beyond node. There is no build step in this module, so no module graph is involved; the desk's acceptance is `bash run.sh` on
the pinned bytes.

## What it must not break

The exported surface (`getLibrary`, `setLibrary`, `subscribeLibrary`, `libraryReady`, `loadLibrary`, `forLogo`, `logoPool`,
`drawLogo`, `BETA_PHRASES`); the `main`/`beta` whitelist at `:81`; the not-ready marker at `:85` for an absent cache; and the
load-failure path at `:99-107`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-logo-cache-read-reports-which-state-it-is-in.patch`, applicable to middots `92beefc85b`,
carrying the acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `92beefc85b`, the acceptance tests named above, and one LEDGER row.
