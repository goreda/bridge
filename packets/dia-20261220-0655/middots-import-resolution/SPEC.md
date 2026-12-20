# middots-import-resolution

Project: middots. Kind: guard.

One claim: Of the 47 distinct relative specifiers the eight files use, exactly four resolve to a file the lane itself carries (`./account.js`, `./sync.js`, `./wipe-recovery.js`, `../src/magic-link-routes.mjs`) and the other 43 resolve outside the lane.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The lane ships eight files and imports from the rest of the tree. Which side of that line each specifier sits on is the difference between a file the lane owns and one it only borrows, and nothing counts it: a specifier that starts resolving inside the lane means a ninth file arrived with the change and the lane's own manifest does not say so.

## What is on the bridge today

The 47 are distinct after the `?v=` suffix is stripped: 43 in the four browser files and 4 more in the service and test files. The four that resolve inside are `./account.js`, `./sync.js`, `./wipe-recovery.js` and `../src/magic-link-routes.mjs`; the remaining 43 resolve outside the eight files.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `INSIDE 4 OUTSIDE 43`, exit 0.
- Red: `import './auth-detach-notice-browser.mjs';` appended to `test/wipe-stranded-sentence-browser.mjs` in a copy that is green first, a specifier that resolves to a lane file -> `INSIDE_SET 5 `, `INSIDE 5 OUTSIDE 43`, exit 1.
- The count base is distinct specifiers, not import lines: a specifier used in three files is counted once, and `INSIDE` plus `OUTSIDE` is the 47. The red arm adds one distinct specifier, so `INSIDE` moves and the total moves with it.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

Limits: specifier resolution is textual against the eight files' directory layout; it does not run a bundler or a browser, so a resolution that exists only at serve time is not covered.

## Pin candidate

- `snapshots/middots-lane1-6db9794/service/test/rebind-double-submit.test.mjs:21` anchor `../src/magic-link-routes.mjs` - the one specifier that resolves inside from a subdirectory

Pin generation stays with ops; this is the candidate, read off the tree named above.
