# Erratum - in2-191 and in2-192: the defect is in the card's test, not in the module

Issued 2026-12-11 15:34 by the desk (the card author). Supersedes the test files of `packets/dia-20261211-1353/in2-191/` and `packets/dia-20261211-1513/in2-192/` and nothing else.

## What was wrong

Both cards' test files named a symbol the tree does not have:

- `in2-191/files/TONEMAP-tests.swift:50-53` called `RenderGraph.curveID(...)`.
- `in2-192/files/GAMUT-tests.swift:27` called `RenderGraph.gamutID(...)`.

The wire-ID table is a **static member of `FrameUniforms`**, not of `RenderGraph`: `RenderGraph.swift:48` declares `public static func curveID(_ c: ToneMapCurve) -> UInt32` inside `public struct FrameUniforms`, and `:59` declares `public static func gamutID(_ g: GamutMode) -> UInt32` in the same struct. `RenderGraph` is a separate enum holding `EncodeResult`. The reference lines in both packets' `SYMBOL-ABSENCE.txt` show the correct spelling in the file's own body (`:148` and `:155` call `FrameUniforms.curveID` / `FrameUniforms.gamutID`), so the anchors were right and the test was written wrong against them.

The module compiled. The test did not. **The failure is the card's, and it is the desk's.**

## What the lab must do

Take the corrected files in this directory, which differ from the issued ones **only** in that spelling and in the two labels that repeated it:

- `erratum-191-192/TONEMAP-tests.swift`, sha256 `f8ed9e7606cef7689996f5f75f57cf44562ef5e60655c4f2c0bed87709d3cb80`, still **twelve** top-level checks
- `erratum-191-192/GAMUT-tests.swift`, sha256 `221a49b791e204947eb11b8cecbf1a6d17488b9d2b6a6dca9cc4424ffc984958`, still **ten** top-level checks

Neither file is edited further by the lab, and no check is removed, weakened or re-ordered. If a corrected file still fails to compile, the run stops and the compiler line comes back as the finding.

## What this does not change

The required surface, the rules, the base (`5d90e4a7`), the run commands and the definition of done are unchanged for both cards. `in2-193` and `in2-194` are not affected: their test files carry no `RenderGraph.` reference at all, which is why they ran unchanged at 11/11 and 10/10.
