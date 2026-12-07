# returns/in2-2 — in2-2 shader twin (lane in2-2, gorav P23, M3)

A Swift generator that reproduces vr180-look.lua's GLSL BYTE FOR BYTE for
every look state in use, with byte-locked fixtures. Foundation only, no new
imports. Source of truth: vr180-look.lua @
488cd02d0121c65bed40bdf722c840c6c8ddef13.

## Module (the return)
- `VRLookShaderTwin.swift` — VRLookState (every value the Lua bakes into
  the text; defaults reproduce the shipped bytes, including the
  VR_PURE_LOOK_ENABLED=false effective-value logic of Lua lines 1411-1416)
  and VRLookShaderTwin with `source` / `extended` / `legacy` / `pack` /
  `d3BudgetSource`. The transform helpers mirror the Lua's vr_replace_once /
  vr_remove_span / gsub semantics exactly (including the one real Lua
  pattern, the [^\n]+ actual-size strip, ported as an explicit scanner).
- `VRLookTemplate.swift` — the template text, D3_TITLE_STATS, both pack
  edit blocks, the pack PARAM injection, the d3_budget helper, and the
  blink-reorder before/after, as Swift literals. GENERATED mechanically by
  `gen_swift.py` (included; usage inside); never hand-transcribed.

## The in-use states (from vr_select_shader, Lua lines 2669-2711)
Three texts: `extended` (D3 title stats + live PARAMs), `legacy` (the
surface-anchor-less strip: vr_default_source + the top-level edits), and
`pack` (3D menu preview: extended + three guarded edits). The pack layouts
(tb/anaglyph/sbs/vr180) are runtime PARAMs inside the one pack text, not
separate texts. The d3_budget rewrite (default-off experiment) is a runtime
pass over any variant: `d3BudgetSource` reproduces it, off = unchanged.

## Fixtures (byte-locked)
`fixtures/{extended,legacy,pack}.glsl` + `SHA256SUMS`:
- extended 39862 bytes sha256 0fb97b85fe444e295f5c04cd0a79882376d0fa7fe3921d2ca94c39f2119f0fee
- legacy   16516 bytes sha256 3abad1559275126ef2bd0ef6b9e9386d1446a94ccc0579c93e9636d539797367
- pack     49805 bytes sha256 b93be90f1b0b19c3c1efa529e560f554b6439d6fb3a367ecc427a7c0f78b8014
Provenance: produced by EXECUTING the real vr180-look.lua under texluajit
(LuaJIT, the same Lua mpv embeds) with an mp stub (`harness.lua`, included),
dumping VR180_LOOK_EXTENDED_SOURCE / VR180_LOOK_LEGACY_SOURCE /
VR180_LOOK_PACK_SOURCE. Not re-derived by hand.

## Harness (not part of the module)
`main.swift` + `sha256.swift` (a harness-only pure-Swift SHA256; Foundation
has none on Linux): generates all three states, byte-compares with the
fixtures, verifies the manifest both ways, checks d3BudgetSource pass-through.

## Scope
- EXECUTED on Swift 6.0.3 Linux x86_64, -O: ALL PASS (test.log) — all three
  states byte-for-byte equal to the Lua's own output, generated sha256 equal
  to the locked manifest, d3_budget off/not-flat-mono unchanged, SHA256
  self-test against the FIPS "abc" vector.
- One extraction subtlety found and fixed by the byte-compare: Lua drops the
  newline immediately after each interpolation's `.. [[`; the first template
  emission kept it (spurious blank lines). gen_swift.py encodes the rule.
- MSL from the same description: NOT YET DELIVERED. This is the remaining
  half of the lane. Its done criterion is inherently gated on the owner's
  build ("MSL for the same states compiles on the owner's build (goreda
  checks that)"), and it cannot be compile-verified on Linux; it will follow
  as VRMSLGenerator.swift emitting per-state MSL from VRLookState, marked
  NOT_RUN pending goreda's compile check.

## Part 2: MSL twin (NOT_RUN on Metal compile; owner checks)
- `VRMSLGenerator.swift` — emits Metal Shading Language from the same
  generated GLSL text via a documented mechanical mapping (the MAPPING
  comment at the top of the file lists every rule: plumbing, type and
  derivative renames, PARAM-to-uniform-struct threading, per-pass hook
  splitting). No shader logic is hand-typed.
- `msl/vr_look_extended.metal`, `msl/vr_look_legacy.metal`,
  `msl/vr_look_pack.metal` — the generated MSL per in-use state. mpv
  multi-pass sources (extended/pack carry the D3_TITLE statistics pre-pass)
  become one fragment entry per pass (`vr_look_d3title_stats_fragment`,
  `vr_look_main_fragment`). The `vr_look_*_fragment` entries are an
  INTEGRATION SEAM template: the owner binds the real pipeline state
  (HOOKED_pos/size and target_size semantics are theirs to wire).
- Scope: the harness checks the emission mechanically (entries present,
  all plumbing/type/derivative tokens translated, directives stripped).
  Whether the MSL COMPILES under Metal is NOT_RUN here — Linux has no
  Metal toolchain; per the lane, goreda checks that on the owner's build.
  If the compile surfaces anything, the fix belongs in VRMSLGenerator's
  mapping rules, never in hand-edits of the .metal files.

## v2 (queue rank 7, desk H-0763 revise; GLSL part integrates unchanged)
- GLSL: no change. Three states byte-for-byte equal to the Lua output, same sha256 manifest (extended 0fb97b85..., legacy 3abad155..., pack b93be90f...). 12 GLSL checks PASS again.
- The desk asked the issuer to write the HOOKED_pos/size and target_size contract for the fragment entries, or mark the entries as not wired. No contract was in the packet or on the bridge (searched README text, lanes/in2-2.md, AUDIT.md), so the entries are marked NOT WIRED. Nothing about the contract was guessed.
- Change: VRMSLGenerator.swift now writes a "NOT WIRED (v2)" comment above the `vr_look_*_fragment` entries and on the `vr.target = vr.size` line. The placeholders stay as before: pos = stage-in uv, size = size of the hooked texture, target = size (stand-in). Only comments changed; no shader code changed. MSL sizes therefore moved: extended 42,432 -> 42,773 B, legacy 17,692 -> 18,009 B, pack 53,184 -> 53,525 B (old numbers in H-0763 no longer apply).
- Harness: new check per state that the NOT WIRED marker is present. 27 PASS lines, ALL PASS (test.log; run as `./t fixtures`, the harness writes msl under the given dir, moved to msl/ here).
- NOT_RUN: Metal compile of the .metal files (needs goreda's build; MSL stays held per the desk until that check), any pipeline wiring, macOS.
