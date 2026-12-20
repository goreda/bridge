# one-import-token-differs

Project: middots. Kind: measure.

One claim: one of the forty-five versioned import specifiers in `app.js` carries a build token no other import uses.
`app.js:12` imports `./conflict-banner.js?v=20261220-prose-conflict-r1`; the other forty-four versioned specifiers carry
`?v=20261219-dispatch-subreason-r1`. The token is the cache key for a module, so a page built with one token can load one
module from a different build than the rest of itself.

## The numbers, each recomputed in this run from the shipped files

| what | value |
| --- | --- |
| versioned import specifiers in `app.js` | 45 |
| with `?v=20261219-dispatch-subreason-r1` | 44 |
| with `?v=20261220-prose-conflict-r1` | 1, at `:12`, `./conflict-banner.js` |
| target file in the export | `conflict-banner.js`, 2,594 bytes |

## What this card does not say

It does not say the newer token is wrong: a module changed after the last sweep should get a new token, and a fresh token is
the correct way to ship a change. It says the sweep is partial - one module moved and forty-four did not - so a reader who
treats the token as "the build this page is" is wrong about one module, and a stale cached `conflict-banner.js` under the
older token would not be replaced by this page.

`app.js` and `conflict-banner.js` ship whole; `files/slices/tokens.tsv` is the desk's extraction of every versioned specifier
with its line, so the lab can check the count against the file without re-running the extraction. Reverse arms:
`files/fixture/arm1` gives line 12 the shared token, `files/fixture/arm2` gives line 1 the odd token; each must turn its own
CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
