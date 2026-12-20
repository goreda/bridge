# Eight pins, every one on bytes that are in the bridge tree

Rule applied: a pin exists only where the file it names is published here, so a reviewer can open the same bytes.
Two trees: `snapshots/main-bytes/gorav-4b651d8d-modules` (149 files) and `snapshots/middots-lane1-6db9794` (10 files).
`PINS.tsv` carries id, tree, file, line, claim class, the literal line, and the claim; a tab inside a literal is written `\t`.

Every literal below was read back from the named line by this packet's own check, 8 of 8.

## P1 - cross-module export vs use

- file: `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVCAtomics/gorav_atomics.h` line 28
- literal: `static inline void *gorav_acell_create(uint64_t initial) {`
- claim: The C module GorAVCAtomics exports the cell create/destroy pair this line declares, and Swift in another module calls it: GorAVCore/Boundary.swift:30 and :46 call gorav_acell_create(0). Measured: declaration on this line, two call sites in GorAVCore.

## P2 - declared count vs tree

- file: `snapshots/main-bytes/gorav-4b651d8d-modules/MAIN-SHA.txt` line 12
- literal: `  Sources/GorAVPlaybackCore     102 files`
- claim: MAIN-SHA declares 102 files under Sources/GorAVPlaybackCore. Measured: find Sources/GorAVPlaybackCore -type f = 102. The five module counts 102+22+5+3+17 = 149, matching MAIN-SHA.txt:18 '149 files in total'.

## P3 - manifest row vs the file it describes

- file: `snapshots/middots-lane1-6db9794/FILES.tsv` line 3
- literal: `app.js\tacc818c4f77206723561def6bab9fdf883cd1a7e\t3145\t6ac2b5dcbc7117ee94d4907bfff8fa429f03847784a3a818183e00efa1a52bb3\t189598\t6db97946cd9b8c7259b32967a625376397b3632c`
- claim: This row's three numbers describe app.js and all three are recomputable: lines column 3145 = wc -l app.js 3145; bytes 189598 = stat 189598; git_blob acc818c4 = sha1('blob 189598\0' + bytes) acc818c4f77206723561def6bab9fdf883cd1a7e.

## P4 - named but absent

- file: `snapshots/main-bytes/gorav-4b651d8d-modules/MAIN-SHA.txt` line 35
- literal: `  commitFrameOutcome: absent. LookDecodeRefusal: absent.`
- claim: MAIN-SHA says two names are absent. Measured over all 149 captured files: grep -rn 'commitFrameOutcome\|LookDecodeRefusal' Sources = 0 hits. The absence claim holds in the captured bytes, and only there.

## P5 - one constant name, two values

- file: `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/LabCropEngine.swift` line 50
- literal: `    public static let maxDim = 32768`
- claim: The same constant name carries two different values in the same module: maxDim = 32768 here, and maxDim = 4096 at LabVobSubDecoder.swift:33 and LabPGSDecoder.swift:38. The card asks which bound applies where, not whether one is wrong.

## P6 - declared count vs the list beside it

- file: `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/LookParameters.swift` line 52
- literal: `    public static let count = 127`
- claim: The declared count equals the number of entries in the table on the following lines: this line says 127, and grep -c 'LookParameter(name:' in the same file = 127.

## P7 - MAIN-SHA field vs the tree

- file: `snapshots/main-bytes/gorav-4b651d8d-modules/MAIN-SHA.txt` line 29
- literal: `  Sources/GorAVPlaybackCore/PlaybackCore.swift  blob f257ee4d22651979548e199d3081aa14f2695edd,`
- claim: MAIN-SHA names PlaybackCore.swift's blob, size and line count (this line plus line 30). Measured on the captured file: sha1('blob 91489\0'+bytes) = f257ee4d22651979548e199d3081aa14f2695edd, 91,489 B, wc -l 1,690.

## P8 - two trees, two digests for one file

- file: `snapshots/middots-lane1-6db9794/MAIN-SHA.txt` line 10
- literal: `  account.js                       4e26e159ba70a724178302f70e4cfd362926d6cb   (main: 2353d969)`
- claim: The lane's account.js and main's are different bytes and both digests are named here. Measured: the lane file's git blob sha1 is 4e26e159ba70a724178302f70e4cfd362926d6cb, the same value FILES.tsv carries; the main digest 2353d969 is not the lane's, which is the point of the comparison.

What is not measured here: product behaviour, compile, and repository origin. These are byte pins, nothing more.
