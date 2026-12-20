# align-the-conflict-banner-token

Project: middots. Kind: change.

The ask: settle the one import specifier that carries a different build token than the rest of the page. `app.js:12` imports
`./conflict-banner.js?v=20261220-prose-conflict-r1`; the other 22 static imports in the same header carry
`?v=20261219-dispatch-subreason-r1`. Two tokens in one page mean the module graph can hold two copies of a shared module -
the banner's own imports are fetched under the newer token while the page's are under the older one - and the difference is
not visible anywhere in the file.

| what | value |
| --- | --- |
| the odd specifier | `:12` `import { mountConflictBanner } from './conflict-banner.js?v=20261220-prose-conflict-r1';` |
| imports carrying the page token | 22 (lines 1-45) |
| imports carrying the newer token | 1 (`:12`) |
| static imports in lines 1-45 | 23 |
| distinct tokens in that range | 2 |

## What the change must do

1. One answer, applied to every import in the header: either `conflict-banner.js` moves to the page token, or the whole
   header moves to the newer one. The card does not pick; it asks which, and the change makes the header uniform.
2. Whatever is chosen, the cache-busting reason is written down beside the token (one comment line at the top of the import
   block), so the next module does not start a third token.
3. `conflict-banner.js`'s own imports are checked in the same pass: a module brought to a new token must not leave its
   dependencies under an older one.

## What it must not break

Every imported binding and its name; the load order of the header; and the page's own service-worker or cache assumptions, if
any are tied to the token string. No module may be imported twice under two tokens after the change.

The scope is desk-read: this slice is `app.js` lines 1-45 of the 3,220-line file at `e64098d5`, shipped whole in the range,
with the file's whole-file sha256 in `files/pins.tsv`. The desk check proves the split exists at the pin; the build and the
page load are the lab's. Reverse arms in `files/arms.tsv`: `arm1` moves the odd import to the page token, `arm2` adds a third
token.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
