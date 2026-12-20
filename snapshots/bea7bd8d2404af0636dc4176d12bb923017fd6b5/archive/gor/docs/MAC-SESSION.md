# ONE MAC SESSION: everything that can be settled in a single sitting

Rules for this page: every line is copy-pasteable, runs from the repository root
(`archive/gor`), needs no approval (no delete, no money, no account, no outbound
message), and either names the expected text or says `BASELINE` meaning the first
line of this run becomes the reference for later runs.

Read against delivery ref `c65779236` (build.sh 6971 lines, tools/land-check.sh 41 lines).

Two markers: `MEASURED` = the expected text is in this repository today;
`BASELINE` = the exact wording is fixed by this run, the rule beside it is the decision.

---

## 1. Build, with whisper (one command)

    bash build.sh --update --whisper

EXPECT (MEASURED): every stage prints `STAGE <name> secs=<n>`, the run ends `rc=0`,
and the last line names the installed app path.
IF WRONG: the failing stage's own line is the answer; stop there. Nothing later in this
page is worth running on a build that did not finish.

## 2. The export encoder was really compiled (two greps, both on the vendored ffmpeg)

    Resources/vendor/mpv/bin/ffmpeg -hide_banner -encoders 2>/dev/null | grep -c hevc_videotoolbox
    Resources/vendor/mpv/bin/ffmpeg -hide_banner -encoders 2>/dev/null | grep -c libx265

EXPECT (MEASURED): `1` and `1`.
IF WRONG: the provider build failed; the app builds without it and the export menu says so
(build.sh:3742 records `export x264/x265 unavailable`). Do not re-run the install; the
provider line in the build log is the evidence.

## 3. libx265 is not a noasm build (one encode, one grep)

    Resources/vendor/mpv/bin/ffmpeg -hide_banner -f lavfi -i color=black:s=64x64:d=0.2 \
      -c:v libx265 -f null - 2>&1 | tee /tmp/p16-x265.txt | grep -i 'x265' | head -3

EXPECT (BASELINE): an `x265 [info]` banner line; the decision rule is that
`grep -ic 'no asm' /tmp/p16-x265.txt` returns `0`. A `1` means the asm primitives were
compiled out (slow export) and the provider build is the defect.

## 4. A real export run

In the app: open a short clip, export HEVC, let it finish. Then:

    grep -rh 'encoder\|outcome' "$HOME/Library/Application Support/gor" --include='*.log' | tail -5

EXPECT (BASELINE): one line naming `hevc_videotoolbox` as the opened encoder and one line
carrying `outcome=done`; the per-frame libavcodec timing sits on the same line family.
IF WRONG: if the encoder line names `libx265` the provider won the selection; if
`outcome=` never reaches `done`, keep the log — that is the defect, not the timing.

## 5. whisper-live is the pinned build

    shasum -a 256 .gor-whisper/whisper-v1.9.6.tar.gz
    ls -1 .gor-whisper/whisper.cpp-1.9.6/CMakeLists.txt
    Resources/vendor/whisper/whisper-live --help 2>&1 | head -1

EXPECT (MEASURED): the tarball hashes to
`7ab15dc88022d2425ad94dcffd8abbf1b6d7018089b4e48d6b40780738e0b445` (build.sh:4794, the
pin), the CMakeLists path prints (build.sh:4797), and the binary prints a non-empty first
line. The pin is `v1.9.6` under `.gor-whisper` (build.sh:4793, :4796), not a machine-local
whisper.cpp checkout.
IF WRONG: a different tarball hash means the download is not the pin; a missing CMakeLists
means the pin root was never unpacked, and the `--whisper` step's own line says why.

## 6. The repository records the installed build (two commands)

    python3 tools/record_installed_version.py --receipt ~/Downloads/gor-install-receipts/<delivery12>.txt \
      --sha <delivery sha> --repo .
    python3 tools/record_installed_version.py --receipt ~/Downloads/gor-install-receipts/<delivery12>.txt \
      --sha <delivery sha> --repo . --check-only

EXPECT (MEASURED): `recorded delivery=<d12> installed_at=<iso> qualification=<word> rows=1`
then `already recorded delivery=<d12> installed_at=<iso> rows=1`.
IF WRONG: `no sha in receipt` (rc=2) means the receipt is the wrong file;
`conflict:` (rc=4 or 5) names the two values that disagree — that is the finding, do not
edit the record by hand.

## 7. The import gate (seven steps, import_order is the seventh)

    bash tools/land-check.sh

EXPECT (MEASURED): seven `rc=0` lines, the seventh named `import_order`, then
`LAND_CHECK green: push`. The first line is `TREE clean`.
IF WRONG: `TREE_DIRTY <n> file(s): ...` names uncommitted work before any gate runs;
`LAND_CHECK red: no push` means the named step's own last line is the defect. A red result
hands the repair on, it does not get pushed around.

## 8. Behaviour observations, one line each (read, do not fix)

Play a 180 clip, then zoom (SHIFT+Ö) three steps, rotate once, open the HUD, drag the
window to a screen edge, and switch crop three times. Then:

    grep -rh '\[3D-ZOOM-RAIL\]' "$HOME/Library/Application Support/gor" --include='*.log' | tail -2
    grep -rh '\[PAD-GOLDEN\]'   "$HOME/Library/Application Support/gor" --include='*.log' | tail -1
    grep -rh 'uiClip='          "$HOME/Library/Application Support/gor" --include='*.log' | tail -2
    grep -rh '\[hudCropBounds\]' "$HOME/Library/Application Support/gor" --include='*.log' | tail -1
    grep -rh '\[gor-vr-fov\]'    "$HOME/Library/Application Support/gor" --include='*.log' | tail -3

EXPECT (MEASURED labels): the four labels appear; `uiClip=0` on the zoomed line; the
`[gor-vr-fov]` values climb in magnitude as the zoom steps.
IF WRONG: no `[gor-vr-fov]` line means the instrument is not in the running script
(check the seeded copy, see REENTRY.md step 0); a non-zero `uiClip` with a rail taller
than the window is the containment defect, and the line carries both numbers.

## 9. What this session answers, in one list

    MEASURED    build finishes with whisper, all stages timed
    MEASURED    hevc_videotoolbox and libx265 both in the vendored encoder list
    BASELINE    x265 asm primitives present (no `no asm`)
    BASELINE    a real export opens hevc_videotoolbox and ends `outcome=done`
    MEASURED    the whisper tarball is the v1.9.6 pin and the binary runs
    MEASURED    the repo row for the installed build is written and re-checks clean
    MEASURED    the import gate prints LAND_CHECK green: push
    MEASURED    HUD, containment, crop and the fov channel each leave their own line

Nine items. Only items 3 and 4 have their exact wording fixed by this run (marked
BASELINE, each with its decision rule); items 1, 2, 5, 6, 7 and 8 have their expected text
already in the repository at c65779236.
