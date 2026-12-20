# middots-cache-token

Project: middots. Kind: guard.

One claim: In the four browser files the lane ships, every relative module specifier (55 occurrences) ends with the identical query token `?v=20261211-capture-chip-r2`, and no other `?v=` value appears anywhere in the eight files.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The token is what makes a browser load the new file instead of the one it cached. One specifier left without it, or one carrying last week's value, serves a stale module to a user and looks like a logic bug in the code that was shipped correctly.

## What is on the bridge today

The four browser files are `account.js`, `app.js`, `sync.js` and `wipe-recovery.js`; the specifiers are counted in the four forms the files use - `from '...'`, `import '...'`, `require('...')` and `import('...')`. They carry 55 relative specifiers in all, each ending with the token, and the token occurs 55 times across the eight files. The six other relative specifiers, all in the service and test files, carry no `?v=` token at all.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `CACHE_TOKEN 55 tokens=1`, exit 0.
- Red: one occurrence in `sync.js` changed to `?v=20261211-capture-chip-r3` in a copy that is green first -> `BARE_SPECIFIER sync.js ./sync-recovery.js?v=20261211-capture-chip-r3`, `CACHE_TOKEN 55 tokens=2`, exit 1.
- The two numbers are counted separately: `55` counts relative specifiers in the four browser files, `tokens=1` counts the distinct `?v=` values across all eight files. A specifier that loses the token keeps the count at 55 and moves `tokens` to 2; both are failures and each names its own line.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

Limits: the check reads the cache token textually in the eight shipped files; it does not fetch any of them over HTTP and does not prove that a browser resolves a fresh token at runtime.

## Pin candidate

- `snapshots/middots-lane1-6db9794/account.js:1` anchor `./vendor.js?v=20261211-capture-chip-r2` - the first of the 55 specifiers the claim counts

Pin generation stays with ops; this is the candidate, read off the tree named above.
