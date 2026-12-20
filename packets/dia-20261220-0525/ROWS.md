# Eight claims measurable on the two trees that are on the bridge

Every row names only files that exist on the bridge: `snapshots/main-bytes/gorav-4b651d8d-modules` (149 files)
and `snapshots/middots-lane1-6db9794` (10 files). Ops generates the pins from these same trees, so both sides
read the same bytes. One row is a fix (red on today's tree, green after the change); seven are guards (green today).

| row | project | kind | the one claim | red arm | pin candidate |
| --- | --- | --- | --- | --- | --- |
| `gorav-import-order` | gorav | fix | No Swift file in the closure imports a module twice, or imports anything after its first declaration. | the duplicate put back in a copy that is green first -> `duplicate import Sources/GorAVSubtitles/SubtitleTypography.swift import Foundation`, `IMPORTS_FAIL 145/146`, exit 1 | `Sources/GorAVSubtitles/SubtitleTypography.swift:84` anchor `import Foundation` |
| `gorav-atomics-triplet` | gorav | guard | The C module in the closure carries all three of its files: the implementation, the header and the module map. | the header removed in a copy -> `missing Sources/GorAVCAtomics/gorav_atomics.h`, `TRIPLET_FAIL 2/3`, exit 1 | `Sources/GorAVCAtomics/module.modulemap:1` anchor `module GorAVCAtomics` |
| `gorav-manifest-coverage` | gorav | guard | FILES.tsv lists every file under Sources and every path it lists exists. | one file added under Sources/GorAVCore in a copy -> `unlisted Sources/GorAVCore/Added.swift`, `COVERAGE_FAIL 149 listed, 150 present, 1 unlisted`, exit 1 | `FILES.tsv:1` anchor `path` |
| `gorav-module-nonempty` | gorav | guard | Each of the five module directories named by the closure holds at least one file. | one module emptied in a copy -> `empty module Sources/GorAVCore`, `MODULES_FAIL 4/5`, exit 1 | `Sources/GorAVCore/Boundary.swift:1` anchor `// Packages/gorav/Sources/GorAVCore/Boundary.swift` |
| `middots-export-unique` | middots | guard | No exported name in the middots tree is exported by two different files. | `export function BoxWord` added to sync.js in a copy -> `duplicate export BoxWord in account.js and sync.js`, `EXPORTS_FAIL 1 duplicate name`, exit 1 | `account.js:96` anchor `export function BoxWord({ word }) {` |
| `middots-eight-files` | middots | guard | The sentence 'The eight files this lane changes' names the same count FILES.tsv carries. | one row removed from FILES.tsv in a copy -> `count claim eight, rows 7`, `COUNT_FAIL`, exit 1 | `MAIN-SHA.txt:6` anchor `The eight files this lane changes against main` |
| `middots-ref-binding` | middots | guard | Every row in middots FILES.tsv carries the capture ref printed in MAIN-SHA.txt. | one row's ref changed in a copy -> `ref mismatch account.js 6db9794... != 6db97946cd9b...`, `REF_FAIL 7/8`, exit 1 | `FILES.tsv:2` anchor `account.js` |
| `middots-test-coverage` | middots | guard | Every file under test/ is listed in FILES.tsv. | a new file under test/ in a copy -> `unlisted test/new-case.mjs`, `TESTS_FAIL 3/4 test files listed`, exit 1 | `test/auth-detach-notice-browser.mjs:1` anchor `// ` |
