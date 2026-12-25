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

1. When `sessionStorage` cannot be read or written, the tab does not reload on its own: a guard that cannot be persisted cannot
   be remembered across the reload, so the reload is not taken, and the reason is recorded where the next check can see it. Fail
   closed, never loop.
2. When `sessionStorage` works, today's behaviour is unchanged: one reload per changed live token, and the guard prevents the
   second reload for the same token.
3. Nothing else moves: the guard is still one-shot per token, the 20-second gap still applies, and the reload still happens only
   after the guard says this token has not been tried.

## What it must not break

`MIN_GAP_MS` (`:11`) and the gap check (`:24`); the typing guard at `:32` - a tab is still never reloaded while the user is in an
input, a textarea, a select or a contenteditable; the visibility and focus triggers (`:41-43`); `busy` still clears in the
`finally`; the fetch stays `cache: 'no-store'` and still reads the token out of `/app.js?v=` (`:30`); and a tab whose storage
works behaves exactly as today.

Acceptance is measurable in three parts: a test that starts a fresh document context twice - a single document simulated twice is
not enough, because `location.reload()` clears in-page memory - loads the second context against the same live token and it does
not reload again, while a changed live token reloads it once; with a storage whose `getItem` and `setItem` throw, neither document
context reloads at all, and each records why the guard could not be persisted; and no document context reloads while the user is
typing, in either storage state.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `53bb8f1d`, the acceptance tests named above, and one LEDGER row.
