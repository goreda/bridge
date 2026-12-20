# middots-test-coverage

Project: middots. Kind: guard.

One claim: Every file under test/ is listed in FILES.tsv.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

A test file that the manifest does not list is a test whose bytes no record pins; it can drift or vanish while the record still reads complete.

## What is on the bridge today

test/auth-detach-notice-browser.mjs, test/wipe-stranded-sentence-browser.mjs and service/test/rebind-double-submit.test.mjs are all listed today.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `TESTS_OK 3/3 test files listed`, exit 0
- Red: a new file under test/ in a copy -> `unlisted test/new-case.mjs`, `TESTS_FAIL 3/4 test files listed`, exit 1
- The red arm proves the copy green before it tampers; every case prints the lines it captured and the exit status it observed.

## Pin candidate

- `test/auth-detach-notice-browser.mjs:1` anchor `/* test/auth-detach-notice-browser.mjs`

Pin generation stays with ops, from the same tree.
