# middots-export-unique

Project: middots. Kind: guard.

One claim: No exported name in the middots tree is exported by two different files.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The tree loads as browser modules that share a global scope; two files exporting the same name is a collision a reader cannot see, and the loader silently keeps one.

## What is on the bridge today

0 duplicate export names today across account.js, app.js, sync.js, wipe-recovery.js, service/src/magic-link-routes.mjs and the two tests.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `EXPORTS_OK 8 files, 0 duplicate names`, exit 0
- Red: `export function BoxWord` added to sync.js in a copy -> `duplicate export BoxWord in account.js and sync.js`, `EXPORTS_FAIL 8 files, 1 duplicate name`, exit 1
- The red arm proves the copy green before it tampers; every case prints the lines it captured and the exit status it observed.

## Pin candidate

- `account.js:96` anchor `export function BoxWord({ word }) {`

Pin generation stays with ops, from the same tree.
