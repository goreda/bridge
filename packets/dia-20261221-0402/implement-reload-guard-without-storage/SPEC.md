# implement-reload-guard-without-storage

Project: middots. Kind: change.
Base: middots 53bb8f1d

The ask, from the desk's own read of middots main `53bb8f1d` (04:00 +0300), in the read/safety family: the tab's reload guard
is the only thing standing between a stale tab and a reload loop. `check()` reads the guard at `:34` inside a `catch { }`, so a
storage that throws leaves `tried` null, the comparison at `:35` never matches, and `:37` reloads - on every focus and every
return to the tab, for the same live token, forever. The write at `:36` is swallowed the same way, and the outer `catch { }` at
`:38` swallows the fetch failure, so a tab that cannot check looks exactly like a tab with nothing to do.

| what | value |
| --- | --- |
| the guard key | `:12` `middots-release-reload` |
| the guard read | `:34` `try { tried = sessionStorage.getItem(GUARD); } catch { }` |
| the loop decision | `:35` `if (tried === live) return;` |
| the guard write | `:36` `try { sessionStorage.setItem(GUARD, live); } catch { }` |
| the reload | `:37` `location.reload();` |
| the swallow around the whole check | `:38` `} catch { } finally { busy = false; }` |
| the typing guard that must stay | `:32` `if (editing()) { lastCheck = 0; return; }` |
| the gap between checks | `:24` `if (now - lastCheck < MIN_GAP_MS) return;` |

The scan scope, named: this one file, `release-watch.js`, 43 lines at `53bb8f1d`. The desk searched it for reads of the guard
(1: `:34`), writes of it (1: `:36`) and paths that call `location.reload` (1: `:37`). Nothing outside this file was searched; the
modules that import it and the server that serves the html are NOT_RUN on this side.

## What the change must do

1. The loop guard does not depend on a storage that can throw: when `sessionStorage` cannot be read or written, the guard is
   kept for the page's lifetime in memory, so a tab reloads at most once per live token whether the storage works or not.
2. A check that cannot complete says so instead of vanishing into `catch { }`: the failure is recorded where the next check can
   see it, so "could not check" is not reported as "nothing to do".
3. Nothing else moves: the guard is still one-shot per token, the 20-second gap still applies, and the reload still happens
   only after the guard says this token has not been tried.

## What it must not break

`MIN_GAP_MS` (`:11`) and the gap check (`:24`); the typing guard at `:32` - a tab is still never reloaded while the user is in an
input, a textarea, a select or a contenteditable; the visibility and focus triggers (`:41-43`); `busy` still clears in the
`finally`; the fetch stays `cache: 'no-store'` and still reads the token out of `/app.js?v=` (`:30`); and a tab whose storage
works behaves exactly as today, one reload per changed token.

Acceptance is measurable in three parts: with a `sessionStorage` whose `getItem` and `setItem` throw, a tab whose live token
differs reloads once and a second check for the same token does not reload again; with a working storage the guard still
prevents the second reload and still permits a new reload when the live token changes again; and no check reloads while the
user is typing, in either storage state.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `53bb8f1d`, the acceptance tests named above, and one LEDGER row.
