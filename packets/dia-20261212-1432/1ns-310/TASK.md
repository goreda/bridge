# 1ns-310 - HUD reference suite: 8 of 19 checks are red, and the model states a zero for values it never measured

Block dia-20261212-1432. Module: `GorAVPlaybackCore` (`HUDStateModel.swift`) and the `hud-state-tests`
runner. Size M1. Base pin: `goreda/gorav` main as read 2026-12-12 14:31 +03 - `Sources/GorAVPlaybackCore/HUDStateModel.swift`
**766 lines** (40,630 B; 766 newlines, ends with one - lines = newlines + 0), `Sources/hud-state-tests/main.swift` **150 lines** (7,039 B; 150 newlines, ends with one), `Sources/hud-state-tests/hud-vectors.json`
**53,333 B** (1,230 newlines, no trailing newline - 1,231 lines by the same rule) (the extractor that produced the desk's copies appends one newline, so no blob or file digest
is claimed here; the line counts and sizes are the desk's measurement).

Provenance: architect block 2446 B5 - "HUD reference tests, 8 of 19 red before and after in2-215: one card
owns these reds." This card is that owner.

## The red, measured at the cut

The desk built the module from the single shipped file and the runner from the shipped sources on Linux
Swift 6.0.3: module build rc=0, runner build rc=0, **run rc=1**, and the runner's own last line:

`FINAL pass=11 fail=8 (vectors 8, compared draws 21)`

Full output, unedited: `files/HUD-RED-19.log` (39,714 B, sha256 `7f2964fd203d2bb131c4...`).

**The eight counted failures are the eight `<vector>.replay` checks, one per vector:**
`V1-all-sections-hdr`, `V2-guard-corrupt-hold`, `V3-fold-toggle-trajectory`, `V4-sync-fold-to-enabled`,
`V5-grain-measure-expiry`, `V6-photon-sdr-modes`, `V7-bright-variants`, `V8-waiting-and-disabled`.

**The eleven that pass are the fixed checks:** `vectors.count`, the seven `guard.*` labels,
`fold.defaults`, `bright.nilIsWaiting`, and the two remaining fixed labels.

**Before and after in2-215 is the same eight** because in2-215 changed only the text of the `FINAL` line;
it added, removed and altered no check. The measurement above is the state of main at the cut, which is
after in2-215.

## Four items, each with its own acceptance line. They are separate on purpose.

### Item 1 - the grain section states `0.00` for values the model never measured

`got  grain  amount: 0.00   fps: 0.00  feed: live` against `want grain  amount: unavailable   fps: 24.00  feed: live`;
`got  grain  strength: 0.00  auto, source noise measured (x0.580)` against `want grain  strength: 0.62`.
The model has no measurement in these steps and prints a number anyway. **A zero is a measurement; the
absence of one is not.** A viewer reading `amount: 0.00` reads "grain is off", which is a claim the model
cannot make. This is the same defect class as a panel that prints "matched" when nothing matched.

Acceptance: no grain line prints `0.00`, `0.0` or an empty value where the model holds no measurement;
where the vectors do supply a measurement, the golden's own values appear. Proving check: the replay
checks for V1, V5, V6, V7 and V8 stop failing on those lines.

### Item 2 - the photon ring value never reaches the model

`got  photon  scene: mid   ring: 0.0 (lvl 0.00)` against `want photon  scene: mid   ring: 12.3 (lvl 0.44)`,
in V3, V4, V5, V6 and V7. This is a wiring gap, not cosmetics: the ring reading is either not fed from the
step inputs or not read where the section is built, so the section prints its initial zero for the whole
trajectory.

Acceptance: the ring value the vectors carry reaches the model, and the drawn `ring:` / `lvl` pair equals
the golden's for every compared draw.

### Item 3 - the trailing space in the golden: the golden is right, the model is wrong

Verdict adjudicated at the cut, before the fix, as the ordering requires. `want "... m: 0.85 "` carries a
trailing space and `got` does not; the same divergence repeats on the `photoff bright `, `photoff chrome `
and `photoff negativ ` header lines.

**Evidence, and it is the harness, not the Lua.** `Sources/hud-state-tests/lua-harness.lua:52-60` replaces
`print`, matches the `gor-osd:` prefix, and appends `s:sub(9)` to `captured_osd` **with no trim and no
padding**. A trailing space in the golden therefore came from the Lua's own string, not from the harness.
So the golden is the Lua's output byte for byte, and the Swift builder that drops the space is the
divergence.

**What the desk could not do:** open `photon-hud.lua` at the version the golden declares (905 lines,
sha256 `2752d3b0d4df...`) - GitHub code search returned HTTP 403 rate limit at the cut. The adjudication
rests on the harness, which is the file that turns the Lua's `print` into the golden. The bridge's own copy
`inputs/198k/mpv/scripts/photon-hud.lua` is **802 lines, sha256 `e2b242c9...`**, a different version, and
was not used for this verdict. If the lab finds the Lua does not emit the space, say so with the Lua's line
and this verdict is withdrawn - that would be a golden defect, a separate card.

Acceptance: section header lines are byte-equal to the golden including the trailing space, proven by the
V1, V2 and V7 replay checks.

### Item 4 - the runner prints 29 `FAIL` lines and counts 8

`grep -c '^FAIL '` on the log gives **29**; the runner's own `FINAL` says **fail=8**. The `<vector>.stepN.osd`
lines are printed by the osd diff helper and do not increment `fail`; only `check(...)` does. A line labelled
`FAIL` that is not counted is a diagnostic that looks like a check - a reader who counts FAIL lines reports
29, and the count that matters is invisible.

Acceptance: either every line labelled `FAIL` is counted, or those lines stop being labelled `FAIL`. The
runner's own number must agree with the number of `FAIL` lines it printed.

## The rule this card does not change

Nothing here changes what the product does. Items 1-3 change what the HUD section *prints* so that it
matches the Lua's own output and stops stating values it never measured. Item 4 changes the runner's
labelling, not a check's verdict. **No check may be weakened to make the suite green, and the vectors are
not to be edited:** the golden is the Lua's output.

## Acceptance, in one line

`FINAL pass=19 fail=0`, exit 0, and the number of `FAIL` lines printed equals the counted failures.

## Base red first

The base is the tree this card was cut from, and the log is that red: `FINAL pass=11 fail=8`, rc=1, the eight
replay checks named above. A run that reports 19/19 without a red-first log from this base is not accepted.

## NOT_RUN

- **`photon-hud.lua` at 905 lines / `2752d3b0` - not opened by the desk** (403 rate limit at the cut). Item 3's
  verdict rests on the harness; the Lua's own line is the lab's to read.
- **macOS: not claimed and not needed.** Everything measured here is Foundation-only and ran on Linux.
