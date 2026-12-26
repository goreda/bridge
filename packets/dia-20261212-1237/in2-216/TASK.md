# in2-216 - IDLEREADING-NAME: the file that declares `IdleState` is named after it

Block dia-20261212-1237. Module: GorAVPlaybackCore. Size S. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `IDLEREADING-NAME`, rank 12 of `IN2-REFILL-r1-2026-12-12.tsv`.

## Base, by reference (no whole-file copies in this packet)

| path | lines | git blob | content sha256 |
|---|---|---|---|
| `Sources/GorAVPlaybackCore/IdleReading.swift` | 58 | `[product blob]` | `1e8ee7879ca8e4e9f8ad3a53201784b8c415099aa493590425f4ded510647e3a` |

2,275 B at `7e9446b5`. Read it with `git rev-parse 7e9446b5:Sources/GorAVPlaybackCore/IdleReading.swift`.

## Why this row, measured

The file declares `IdleState` (`:11`), `IdleRefusal` (`:28`) and `readIdle(from:property:)` (`:48`). The string **`IdleReading` appears 0 times in the whole repo** - a code search returns no file at all, and the file's own header (`:1-6`) does not contain it either. So a reader who searches for the type the file is named after finds nothing, and a reader who opens the file finds a type the name never promised.

**The type is real and consumed:** `Sources/GorAVPlaybackCore/PlaybackStateReading.swift` reads `IdleState`. Nothing is wrong with the contents; the file name is the only thing that lies.

## The rule this card pins

**A file is named after what it declares.** Rename `Sources/GorAVPlaybackCore/IdleReading.swift` to `Sources/GorAVPlaybackCore/IdleState.swift`, and change **nothing inside it**: same 58 lines, same bytes, same symbols, same doc comments.

## Build neutrality, measured (this is why the rename needs no manifest edit)

`Package.swift:180` declares the target as `.target(name: "GorAVPlaybackCore", dependencies: ["GorAVCAtomics", "GorAVCore", "GorAVNativeProbeKit"], path: "Sources/GorAVPlaybackCore")` - **no `sources:` list**. The directory is the input, so a file's name is not a build input for this target and the rename compiles the same code. Targets that do carry an explicit `sources:` list (e.g. `timing-ledger-tests` at `:215-216`) would need the list updated; this one does not.

## Red first, then green

`files/rename-check.sh` is the card's check, and it is **red on the base**:

- base: `test ! -e Sources/GorAVPlaybackCore/IdleReading.swift` fails -> exit **1** (measured)
- after the rename: `RENAME_CHECK_PASS 1e8ee787...`, exit **0** (measured)

It asserts four things: the old name is gone, the new name exists, the file still declares `IdleState`, `IdleRefusal` and `readIdle`, and its bytes are **unchanged** (the content sha256 above is pinned in the script, so a rename that also edits the file fails the card).

## Claims, and which of them this card can prove (the split, stated)

1. **The name is wrong and the rename fixes it** - `IdleReading` 0 hits repo-wide; after the rename the file name and its principal type agree. **Proven on the desk**: the check script is red on the base copy and green on the renamed copy, both measured here.
2. **The bytes do not move** - the script pins the content sha256. **Proven on the desk**, same run.
3. **The module still builds after the rename** - **NOT_RUN (desk)**: `GorAVPlaybackCore` needs `GorAVAtomics` and `GorAVCore` (`IdleState` references `ObservationProperty` from `GorAVCore`), so the module does not build on the desk box. This row covers **claim 3 only**, and it means **not accepted**: the card is accepted for claims 1 and 2, and the lab's module build is what closes claim 3.

## What the lab does

```
git mv Sources/GorAVPlaybackCore/IdleReading.swift Sources/GorAVPlaybackCore/IdleState.swift
sh rename-check.sh          # RENAME_CHECK_PASS <sha256>, exit 0
swift build --target GorAVPlaybackCore
```

No other file changes. No manifest edit. No symbol renamed.

## Definition of done

Return the rename, the `RENAME_CHECK_PASS` line, the module build result, and one LEDGER line for `IDLEREADING-NAME`.
