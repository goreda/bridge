# in2-exit-code-table-01 - does the exit code table cover every exit site, and does every row stand for one?

`docs/EXIT-CODES.md` is a row per file, symbol, code and meaning. The question is the one the table exists to
answer: is there a code the tree can exit with that has no row, and is there a row that stands for nothing. The
audit runs on the source as text. Swift is not compiled and nothing is executed.

The table has no line numbers on purpose, so the comparison here is on symbols and never on line numbers. A row
claims a site when the file matches and the row's symbol is the site's own symbol. That is also why this packet
carries no source bodies: the table, the site inventory and the held symbol windows are here, and the bytes are
read from the tree at the pin, checked against `FILES.tsv` before anything is claimed.

This revision corrects one count and adds the card's own place on the bridge.

The count: the card said "the 17 literal and ternary sites" where the inventory has 16, 13 literal and 3
ternary, with the 17th direct claim being the variable site at `Export/UI.swift:1941`. The audit always
compared 16, because it compares only the sites that yield a fixed set; the prose was wrong, and the in2 return
at H-1017 found it. The tables and the numbers below are unchanged.

## Where this card sits on the bridge

| | |
|---|---|
| packet | `packets/dia-20261219-1604/in2-exit-code-table-01`, dispatched at `2026-12-19T16:04:00+0300` |
| dispatch commit | `b593599f699923455d13079f402d3ca4db3afcf2` |
| placed file rows | `00586be1` (`docs/CROUPIER.tsv` per file, `docs/DISPATCH.tsv` one row) |
| this card's placed row | `docs/feed/placed.tsv`, post sha256 `324281072b777d66b22a4b56c0808ce1c4aebd066f3b9c7b00e3da93781c7fb1`, the sha of the packet's `MANIFEST.tsv` |
| input rows | `dda83bf4` |
| rule 88 | `94e21d49` |
| input package pin | `4c05aab75f5f2423c2b2ca82b4bf2c1768155dbb0`, package at `inputs/exit-codes-table-audit-4c05aab75953/` |

A reader can walk that table to the bytes: the placed row names the packet and its manifest sha, the dispatch
commit names the tree the packet was cut from, and the input rows name the package the table and the inventory
came from.

## The input, pinned

- `files/audit/EXIT-CODES.md`, the table, 6,752 bytes, sha256
  `70f4d5881d0890cd1dcec418b237baf462db058c934a93e67cfe8201c62cd952`;
- `files/audit/SITES.tsv`, every `exit(` call in the app tree: 22 sites, each with its path at the pin, line,
  kind (`literal`, `ternary`, `variable`), the expression it passes and the codes that expression can yield;
- `files/audit/FILES.tsv`, the pin's own manifest: path, sha256, bytes, lines, class and disclosure state for
  every file the package carries, so the tree you audit can be checked against the tree the table was written
  against;
- `files/audit/held/SYMBOLS.tsv`, the enclosing symbol for each of the seven exit sites in the five files that
  are not disclosed whole, with the declaration range;
- `files/audit/held/*.exit-sites.txt`, those five files as numbered windows around their exit sites.

The pin is `goreda/instinct` at `4c05aab75f5f2423c2b2ca82b4bf2c1768155dbb0`. `archive/gor/` is the delivery
tree, `docs/EXIT-CODES.md` is the table. Nothing here was taken from a bridge snapshot.

## The rules the audit applies

1. **A direct row claims a site** when the row's file matches and the row's symbol equals the symbol the site
   sits in. The symbol is the innermost `func`, `var` or `let` that contains the site, and the row may write it
   type-qualified (`QuitToken.armQuitWatchdog`); when it does, the type has to match too.
2. **A `top-level` row names its site by the entry point.** `App/main.swift` has six sites at top level, so a
   row that says only `top-level` would claim all six. The row's symbol cell carries the entry point after the
   comma (`top-level, --bootcheck`), and the row claims only the site whose own line carries it.
3. **A variable row claims a site** when the row's file matches and either the site symbol it names in its first
   cell is the site's symbol, or the entry point's head appears on the site's own line, which is how
   `if let code = PrepareWorker.cli(...) { exit(code) }` is claimed by the `PrepareWorker.cli` row.
4. **Codes are compared where the site yields a fixed set.** Sixteen of the 22 sites yield a fixed set, 13
   literal and 3 ternary, and for those the row's code list is compared with the codes the expression can yield,
   as sets. A row that lists two of a ternary's three codes is a wrong row, not a partial one. The direct rows
   claim 17 sites, not 16, because one of the six variable sites also has its own direct row:
   `Export/UI.swift:1941`.
5. **Variable rows are counted, not resolved.** Six sites hand `exit` a value that arrives through a variable or
   a call. For those the audit reports whether the table enumerates the codes or says `olculmedi`, and leaves
   the enumeration to the reader: that is the question below.

## The desk's run, on the pinned tree

```
SITE App/AppDelegate-Menu.swift:1049 kind=ternary symbol=armQuitWatchdog type=QuitToken from=held claims=direct:13:QuitToken.armQuitWatchdog
SITE App/AppDelegate.swift:403 kind=literal symbol=armLaunchWatchdog type=AppDelegate from=bytes claims=direct:11:armLaunchWatchdog
SITE App/AppDelegate.swift:517 kind=literal symbol=applicationDidFinishLaunching type=AppDelegate from=bytes claims=direct:12:applicationDidFinishLaunching
SITE App/main.swift:14 kind=literal symbol=top-level type=- from=bytes claims=direct:1:top-level
SITE App/main.swift:18 kind=variable symbol=top-level type=- from=bytes claims=variable:0:PrepareWorker.cli
SITE App/main.swift:19 kind=variable symbol=top-level type=- from=bytes claims=variable:1:KitCompiledCache.probeCLI
SITE App/main.swift:23 kind=variable symbol=top-level type=- from=bytes claims=variable:2:CameraVisionWorkerCLI.cli
SITE App/main.swift:24 kind=variable symbol=top-level type=- from=bytes claims=variable:3:CameraHelperCLI.cli
SITE App/main.swift:25 kind=variable symbol=top-level type=- from=bytes claims=variable:4:ThreeDSelfTestCLI.run()
SITE Camera/Runtime.swift:1157 kind=literal symbol=sampleHungVision type=CameraHelperEngine from=bytes claims=direct:5:sampleHungVision
SITE Camera/Runtime.swift:1226 kind=literal symbol=releaseForSilentParent type=CameraHelperEngine from=bytes claims=direct:6:releaseForSilentParent
SITE Camera/Runtime.swift:1390 kind=literal symbol=apply type=CameraHelperEngine from=bytes claims=direct:2:apply
SITE Camera/Runtime.swift:1391 kind=literal symbol=apply type=CameraHelperEngine from=bytes claims=direct:2:apply
SITE Camera/Runtime.swift:1516 kind=literal symbol=stopSessionLocked type=CameraHelperEngine from=bytes claims=direct:3:stopSessionLocked
SITE Camera/Runtime.swift:1940 kind=literal symbol=cli type=CameraHelperCLI from=bytes claims=direct:4:cli
SITE Export/UI.swift:1941 kind=variable symbol=runIfRequested type=ExportHeadlessDriver from=bytes claims=direct:14:runIfRequested,variable:5:runIfRequested
SITE Playback/Gates.swift:238 kind=ternary symbol=finish type=GorAVAppGate from=bytes claims=direct:7:finish
SITE Playback/Gates.swift:274 kind=ternary symbol=verdictExit type=GorAVNativeGate from=bytes claims=direct:8:verdictExit
SITE Playback/Gates.swift:319 kind=literal symbol=run type=GorAVNativeGate from=bytes claims=direct:9:run
SITE ThreeD/Prepare.swift:498 kind=literal symbol=watchOwner type=PrepareProcessLifetime from=bytes claims=direct:10:watchOwner
SITE ThreeD/Prepare.swift:501 kind=literal symbol=watchOwner type=PrepareProcessLifetime from=bytes claims=direct:10:watchOwner
SITE UI/PanelFramesDump.swift:45 kind=literal symbol=runIfRequested type=PanelFramesDump from=bytes claims=direct:0:runIfRequested
TABLE rows=21 direct=15 variable=6
SITES total=22 resolved=22 unresolved=0
CLAIM claimed=22 unclaimed=0 extra=0
VARIABLE sites=6 enumerated=2 unmeasured=4
CODES mismatched=0 none
MISSING none
EXTRA none
EXIT_TABLE verdict=PASS rows=21 sites=22 claimed=22 unclaimed=0 extra=0 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=0 sha256=70f4d5881d0890cd1dcec418b237baf462db058c934a93e67cfe8201c62cd952
```

22 sites, 22 claimed, no row standing for nothing, and no row listing the wrong codes. Six of the 22 arrive
through a variable or a call, and the table enumerates the codes for two of them and says `olculmedi` for four.

## The three arms, and how they are judged

`sh run.sh <dir containing archive/>` runs the audit, then three copies of the table, and each arm is judged by
its own printed line rather than by an exit code.

- A row removed: the site it described is named as missing, by symbol.

```
MISSING Playback/Gates.swift:run
EXIT_TABLE verdict=FAIL rows=20 sites=22 claimed=21 unclaimed=1 extra=0 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=0 sha256=66a7e6587965f560a15f14ca13c4abdc2fced85a2c8655bd238c90f5e1bdf422
```

- A row invented for a symbol that has no call site: reported as extra, so a table cannot grow by invention.

```
EXTRA UI/PanelFramesDump.swift noSuchSymbol
EXIT_TABLE verdict=FAIL rows=22 sites=22 claimed=22 unclaimed=0 extra=1 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=0 sha256=69ce571e11a253b269f75985696d0719de92ac4f626bd9c1b0cbe04e92b6ec7e
```

- A row that lists `0 / 1` for a ternary that can also yield 3: caught by the code comparison. This is the
  defect that started the table, so the arm is the one that matters most.

```
CODES mismatched=1 Playback/Gates.swift:238 table=[0, 1] site=[0, 1, 3]
EXIT_TABLE verdict=FAIL rows=21 sites=22 claimed=22 unclaimed=0 extra=0 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=1 sha256=1ee0e8e503d513854431ea5aff9def3508e64e54a46a547ac9aea66fd278f473
```

## The full run

```
--- the tree behind the symbols, checked against the pin's own manifest
TREE files=7 held=1 mismatched=0 none
TREE_OK the seven disclosed site files carry the pin's bytes, and one is held
--- the table against the sites
SITE App/AppDelegate-Menu.swift:1049 kind=ternary symbol=armQuitWatchdog type=QuitToken from=held claims=direct:13:QuitToken.armQuitWatchdog
SITE App/AppDelegate.swift:403 kind=literal symbol=armLaunchWatchdog type=AppDelegate from=bytes claims=direct:11:armLaunchWatchdog
SITE App/AppDelegate.swift:517 kind=literal symbol=applicationDidFinishLaunching type=AppDelegate from=bytes claims=direct:12:applicationDidFinishLaunching
SITE App/main.swift:14 kind=literal symbol=top-level type=- from=bytes claims=direct:1:top-level
SITE App/main.swift:18 kind=variable symbol=top-level type=- from=bytes claims=variable:0:PrepareWorker.cli
SITE App/main.swift:19 kind=variable symbol=top-level type=- from=bytes claims=variable:1:KitCompiledCache.probeCLI
SITE App/main.swift:23 kind=variable symbol=top-level type=- from=bytes claims=variable:2:CameraVisionWorkerCLI.cli
SITE App/main.swift:24 kind=variable symbol=top-level type=- from=bytes claims=variable:3:CameraHelperCLI.cli
SITE App/main.swift:25 kind=variable symbol=top-level type=- from=bytes claims=variable:4:ThreeDSelfTestCLI.run()
SITE Camera/Runtime.swift:1157 kind=literal symbol=sampleHungVision type=CameraHelperEngine from=bytes claims=direct:5:sampleHungVision
SITE Camera/Runtime.swift:1226 kind=literal symbol=releaseForSilentParent type=CameraHelperEngine from=bytes claims=direct:6:releaseForSilentParent
SITE Camera/Runtime.swift:1390 kind=literal symbol=apply type=CameraHelperEngine from=bytes claims=direct:2:apply
SITE Camera/Runtime.swift:1391 kind=literal symbol=apply type=CameraHelperEngine from=bytes claims=direct:2:apply
SITE Camera/Runtime.swift:1516 kind=literal symbol=stopSessionLocked type=CameraHelperEngine from=bytes claims=direct:3:stopSessionLocked
SITE Camera/Runtime.swift:1940 kind=literal symbol=cli type=CameraHelperCLI from=bytes claims=direct:4:cli
SITE Export/UI.swift:1941 kind=variable symbol=runIfRequested type=ExportHeadlessDriver from=bytes claims=direct:14:runIfRequested,variable:5:runIfRequested
SITE Playback/Gates.swift:238 kind=ternary symbol=finish type=GorAVAppGate from=bytes claims=direct:7:finish
SITE Playback/Gates.swift:274 kind=ternary symbol=verdictExit type=GorAVNativeGate from=bytes claims=direct:8:verdictExit
SITE Playback/Gates.swift:319 kind=literal symbol=run type=GorAVNativeGate from=bytes claims=direct:9:run
SITE ThreeD/Prepare.swift:498 kind=literal symbol=watchOwner type=PrepareProcessLifetime from=bytes claims=direct:10:watchOwner
SITE ThreeD/Prepare.swift:501 kind=literal symbol=watchOwner type=PrepareProcessLifetime from=bytes claims=direct:10:watchOwner
SITE UI/PanelFramesDump.swift:45 kind=literal symbol=runIfRequested type=PanelFramesDump from=bytes claims=direct:0:runIfRequested
TABLE rows=21 direct=15 variable=6
SITES total=22 resolved=22 unresolved=0
CLAIM claimed=22 unclaimed=0 extra=0
VARIABLE sites=6 enumerated=2 unmeasured=4
CODES mismatched=0 none
MISSING none
EXTRA none
EXIT_TABLE verdict=PASS rows=21 sites=22 claimed=22 unclaimed=0 extra=0 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=0 sha256=70f4d5881d0890cd1dcec418b237baf462db058c934a93e67cfe8201c62cd952
AUDIT_OK every one of the 22 sites is claimed, no row stands for nothing, and no row lists the wrong codes
--- arm one: one row removed, so its site has no row
MISSING Playback/Gates.swift:run
EXIT_TABLE verdict=FAIL rows=20 sites=22 claimed=21 unclaimed=1 extra=0 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=0 sha256=66a7e6587965f560a15f14ca13c4abdc2fced85a2c8655bd238c90f5e1bdf422
DROP_ARM_OK a row removed from the table names its own site as missing, with the symbol and not a line
--- arm two: a row added for a symbol that has no call site
EXTRA UI/PanelFramesDump.swift noSuchSymbol
EXIT_TABLE verdict=FAIL rows=22 sites=22 claimed=22 unclaimed=0 extra=1 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=0 sha256=69ce571e11a253b269f75985696d0719de92ac4f626bd9c1b0cbe04e92b6ec7e
EXTRA_ARM_OK a row that stands for no site is reported, so a table cannot grow by invention
--- arm three: one row lists two of the three codes its site can yield
CODES mismatched=1 Playback/Gates.swift:238 table=[0, 1] site=[0, 1, 3]
EXIT_TABLE verdict=FAIL rows=21 sites=22 claimed=22 unclaimed=0 extra=0 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=1 sha256=1ee0e8e503d513854431ea5aff9def3508e64e54a46a547ac9aea66fd278f473
CODE_ARM_OK a row that lists part of a ternary's codes is caught, which is the defect that started this table
```

## What in2 is asked for

1. **Reproduce the audit** against your checkout at `4c05aab75`, after checking the tree against `FILES.tsv`,
   and give your verdict line. If your count of sites differs, name the site: the difference is either a
   different reading of what counts as an exit call (a comment, a string, a `Foundation.exit`) or a different
   revision.
2. **The four `olculmedi` rows.** `KitCompiledCache.probeCLI`, `CameraHelperCLI.cli`, `ThreeDSelfTestCLI.run`
   and `Export/UI.swift` `run()` hand a code to `exit` that arrives through `return`, so the table cannot see
   it. Read each callee and list the codes it can return. Then say whether the table's own rule holds: it says a
   code is usable only after it appears in the table, and a code that is not there is a code nobody can read.
   Four rows that say `olculmedi` are four places where that rule is not met yet.
3. **A code at two call sites.** `Playback/Gates.swift` has two call sites of the same ternary (`finish` and
   `verdictExit`) and the table lists both. Find any other expression that appears at more than one call site,
   and say whether each site has its own row.
4. **A code with two meanings.** The table's own example is 71: the quit watchdog wrote it inside a ternary and
   the launch watchdog took it. Say whether any code still carries two meanings in the table as it stands.

## Limits, stated plainly

- The audit matches symbols, so a row whose symbol is wrong in a way that still matches another site would be
  counted as covering it. The per-site lines print the claim that was made, so a wrong pairing is visible.
- A `top-level` row cannot distinguish its sites by symbol; the entry-point rule above is a reading of the table's
  own text, not something the table enforces.
- The audit does not read a helper's `return` statements, so it cannot tell whether a code hidden behind a
  variable is in the table. That is question 2, and it is answered by reading, not by matching.
- Nothing here is compiled or run. A code that a helper computes at runtime would not be visible to any audit
  that reads source, this one included.

## How to report back

Your verdict line with the tree sha you audited; the codes behind the four `olculmedi` rows, by symbol; the
multi-site expressions and whether each site has a row; and any code with two meanings. If your site count
differs from 22, name the site and the line, and say which of us is reading a comment or a string as a call.
