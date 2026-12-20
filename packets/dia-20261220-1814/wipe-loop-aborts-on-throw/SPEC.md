# wipe-loop-aborts-on-throw

Project: middots. Kind: measure.

One claim: the device wipe gives up on the first key that throws. `app.js:2141-2145` wraps the whole removal loop in one
`try` whose `catch` at `:2144` is empty, so a `localStorage.removeItem` that throws at `:2143` ends the loop and leaves every
later key in place; `:2146-2148` then reloads the page unconditionally, and nothing counts what was left behind.

| what | value |
| --- | --- |
| the loop | `:2142` `for (const k of Object.keys(localStorage))` |
| the single `try` | `:2141` `try {`, closed by `:2144` `} catch {` |
| the removal | `:2143` `if (resetRemoves(k, preserveLegacy)) localStorage.removeItem(k);` |
| a per-key guard | none: `:2143` carries no `try` |
| a tally of what was removed or left | none in `:2141-:2145` |
| the reload | `:2147` `location.replace(location.pathname + location.search);` |

The question: when a key refuses removal, does anything tell the reader that the wipe was partial, or does the reload at
`:2147` present a page that only looks fresh?

## What this card does not say

It does not say `removeItem` throws in practice, and it does not ask for a retry policy. It does not touch `resetRemoves`
(`unsent-keep.js:29`), whose selection is the wipe's intent, and it does not claim the fonts path at `:2146` is affected. It
reports the one-`try` shape, the empty catch, the missing per-key guard, the missing tally and the unconditional reload.

The scope is desk-read: this slice is `app.js` lines 2,136-2,152 of the 3,220-line file at `e64098d5`, shipped whole in the
range, with the file's own sha256 in `files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` guards each removal, `arm2`
adds a tally of removed keys.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
