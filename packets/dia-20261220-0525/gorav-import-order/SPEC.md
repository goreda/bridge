# gorav-import-order

Project: gorav. Kind: fix.

One claim: No Swift file in the closure imports a module twice, or imports anything after its first declaration.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

SubtitleTypography.swift imports Foundation at line 5 and again at line 84, the second one after declarations have started. The duplicate is invisible to a reader scanning the top of the file, and the late one is the kind of line a patch anchor slides past.

## What is on the bridge today

Sources/GorAVSubtitles/SubtitleTypography.swift:84 - `import Foundation`; the same file also carries it in its header block.

The delivery tree's line numbers differ from the snapshot's (there the header import is line 1, not line 5); the check matches by content, not by line. Seven other files import inside `#if canImport(...)` blocks, which is conditional compilation and out of scope: the checker must treat `#if/#else/#endif` as non-declarations, or it will report those seven as defects.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `IMPORTS_OK 146/146 files, 0 findings`, exit 0 (the tree with the known duplicate removed).
- Red: that green copy with `import Foundation` appended to `Sources/GorAVCore/Boundary.swift` -> `duplicate import Sources/GorAVCore/Boundary.swift import Foundation`, `IMPORTS_FAIL 145/146 files, 1 finding`, exit 1.
- The count base is files: `145/146` counts files without a finding against files scanned, and the findings are counted separately beside it. A file with two duplicates is one affected file and two findings.
- The red arm starts from the green copy, never from today's tree: today's tree is already red at SubtitleTypography.swift:84, and a red result on it would not show what the new line did.

## Pin candidate

- `Sources/GorAVSubtitles/SubtitleTypography.swift:84` anchor `import Foundation`

Pin generation stays with ops, from the same tree.
