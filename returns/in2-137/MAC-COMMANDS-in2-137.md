# in2-137 REISSUE of in2-133: Mac commands for M0 and M1 to M6 (M0 = id check, first), layout gap closed. Bridge last read 12:22 UTC Dec 9 (tip 059b403d). Lab: in2.
[R137] Changes against in2-133 (after in2-136 and desk 1500): M2, M3, M4 and M2g now print whether layout ran (needsLayout and the label frames before and after layoutSubtreeIfNeeded, and window=), take an optional argument `win` that hosts the view in an NSWindow, and their save notes say: all-zero frames with needsLayout unchanged mean layout did NOT run, not that nothing was refused. M0, M1, M5, M6 are the in2-133 text. Changes of in2-133 against in2-130 are marked [R133]: M2, M3 and M4 now run on the archive presenter copy only (in2-131 row 12: the gorav copy has no subtitleVideoRect, subtitleLayoutRefused or setSubtitlePosition, so those programs do not compile there); the gorav copy gets its own probe M2g; M5 names the copy of its cited line. M0, M1 and M6 are the in2-130 text.
Plan only. EXECUTED on Linux (Swift 6.0.3, this box): the M0 recipe, built and run, output below. NOT_RUN everywhere else: M1 to M6 need a Mac with Xcode (AppKit, macOS target, the gorav package). The M1 to M4 code is the in2-102 code, written from a source read and never compiled; if the compiler objects, adjust names and say so in the save file.
[R133] GORAV is the goreda/gorav package (Package.swift names GorAVSubtitles and the test programs). ARCHIVE is the archive copy (snapshots/LATEST/archive/gor/Packages/gorav, 1461-line MetalPresenter.swift). The two presenter files differ (in2-98 (a)).
Setup, once: `export BRIDGE=~/bridge GORAV=<path to goreda/gorav> ARCHIVE=<path to archive/gor/Packages/gorav> OUT=~/returns-from-mac; mkdir -p $OUT; git clone https://github.com/goreda/bridge.git $BRIDGE` (or `git -C $BRIDGE pull`). Work in scratch copies, never in the product tree. First save: `sw_vers > $OUT/00-versions.txt; xcodebuild -version >> $OUT/00-versions.txt; swift --version >> $OUT/00-versions.txt`.

## M0 content-id check (in2-127 row 17). Settles: no float or byte difference on Darwin in the id hash.
mkdir -p ~/m0/Sources/GorAVSubtitles ~/m0/Sources/ids && cd ~/m0
cp $BRIDGE/returns/in2-94/stack2/*.swift Sources/GorAVSubtitles/ && cp $BRIDGE/returns/in2-107/src-programs/ids.swift Sources/ids/main.swift
printf '%s\n' '// swift-tools-version:5.9' 'import PackageDescription' 'let package = Package(name: "ids130", targets: [' '  .target(name: "GorAVSubtitles", path: "Sources/GorAVSubtitles"),' '  .executableTarget(name: "ids", dependencies: ["GorAVSubtitles"], path: "Sources/ids")])' > Package.swift
swift build > $OUT/M0-build.txt 2>&1; swift run ids > $OUT/M0-ids.txt 2>&1
Pass = M0-ids.txt equals these 9 lines (EXECUTED on Linux, stack 2 module, Swift 6.0.3, tools 5.9): ID srt fd7ba76017ddb8c7 / ID ass 2f2766dbfbfafcaa / ID empty e4bc4fd9252be94f / ID vtt-none, vtt-align-start, vtt-align-end, vtt-line all 3c06d188688acc2b / EQ none==align-start true / EQ align-start==align-start true. Any other value: stop, keep M0-ids.txt, and send it back; the first differing line names the row to check. A build error here comes before any other step (Swift version differs from 6.0.3). The ids belong to the stack 2 files; plain LATEST was not measured for ids here.

## M1 AppKit measures empty, newline and blank labels. Settles D4; informs D1. Needs: AppKit only.
mkdir -p ~/m1/Sources/m1 && cd ~/m1
printf '%s\n' '// swift-tools-version:5.9' 'import PackageDescription' 'let package = Package(name: "m1", platforms: [.macOS(.v13)], targets: [.executableTarget(name: "m1", path: "Sources/m1")])' > Package.swift
cat > Sources/m1/main.swift <<'EOS'
import AppKit
let l = NSTextField(wrappingLabelWithString: ""); l.alignment = .center
l.font = .systemFont(ofSize: 22, weight: .medium); l.isSelectable = false
for s in ["", "\n", "\n\n", "   ", "\t", "x", "x\n", "\nx", "x\n\nx"] {
  l.stringValue = s
  let h = l.cell!.cellSize(forBounds: NSRect(x: 0, y: 0, width: 1232, height: .greatestFiniteMagnitude)).height
  print(s.debugDescription, h) }
EOS
swift run m1 > $OUT/M1-cellsize.txt 2>&1
Save: 9 lines. Read: "" prints 0 means an empty cue refuses the layout of both labels (model H0 of in2-98); a line height means an empty strip (H1). "\n", "\n\n", "   " say whether ASS \N and blank VTT cues behave the same.

## M2 real presenter view with an empty cue, then M3 position change. [R133] ARCHIVE copy only. Settles D4. Needs: debug build of GorAVMetalPresenter from $ARCHIVE.
rm -rf ~/m2 && cp -R $ARCHIVE ~/m2 && mkdir -p ~/m2/Sources/m2probe && cd ~/m2
Edit ~/m2/Package.swift: add to targets: .executableTarget(name: "m2probe", dependencies: ["GorAVMetalPresenter", "GorAVSubtitles"], path: "Sources/m2probe")
cat > Sources/m2probe/main.swift <<'EOS'
@testable import GorAVMetalPresenter
import GorAVSubtitles; import AppKit
let v = MetalPresenterView(frame: NSRect(x: 0, y: 0, width: 1280, height: 720)); v.subtitleVideoRect = { v.bounds }
if CommandLine.arguments.contains("win") { let w = NSWindow(contentRect: v.frame, styleMask: [.titled], backing: .buffered, defer: true); w.contentView = v }
func fr() -> String { v.subviews.compactMap { $0 as? NSTextField }.map { "hidden=\($0.isHidden) \($0.frame)" }.joined(separator: " | ") }
func cue(_ l: [String]) -> SubtitleCue { SubtitleCue(index: 1, startSeconds: 0, endSeconds: 1, lines: l) }
let cases: [([String]?, [String]?)] = [([], nil), ([""], nil), (["a"], []), ([], ["a"]), (["a"], nil), (["", ""], nil)]
for (p, s) in cases { v.displayCues(primary: p.map(cue), secondary: s.map(cue)); let n0 = v.needsLayout, f0 = fr(); v.layoutSubtreeIfNeeded()
  print(p, s as Any, "window=\(v.window != nil) needsLayout \(n0)->\(v.needsLayout) refused:", v.subtitleLayoutRefused, "before:", f0, "after:", fr()) }
v.displayCues(primary: cue([]), secondary: nil); print("M3 empty", v.setSubtitlePosition(50))
v.displayCues(primary: cue(["a"]), secondary: cue([])); print("M3 a+empty", v.setSubtitlePosition(50))
EOS
swift run -c debug m2probe > $OUT/M2-M3-before.txt 2>&1; swift run -c debug m2probe win > $OUT/M2-M3-before-win.txt 2>&1
Save: 6 refusal lines plus 2 Bool lines, per file (no window, and `win`). [R137] FIRST check that layout ran: every row of the first file prints window=false; layout ran if needsLayout goes true->false or the after frames differ from the before frames. If every after frame is the zero rect and needsLayout stays true, layout did NOT run: refused false then means nothing, not "no refusal"; send that file back and use the `win` file. Documented (NSView.layoutSubtreeIfNeeded): it updates the layout of the view and its subviews "if needed"; the page says nothing about a view with no window, so both runs are kept. Read: refused true on row 1 or 3 confirms the pair refusal; false in an M3 line (only if layout ran, as above) means setSubtitlePosition measured a zero-height shown label; the unsupportedCommand reading comes from EmbeddedSession :448-450 (in2-98), a path this probe does not run [R137]. Source: subtitleVideoRect :69, subtitleLayoutRefused :71, displayCues :93, setSubtitlePosition :157 (archive copy, in2-98).

## M2g [R133] the gorav copy has no refusal logic: its own probe, frames only. Needs: debug build of GorAVMetalPresenter from $GORAV.
rm -rf ~/m2g && cp -R $GORAV ~/m2g && mkdir -p ~/m2g/Sources/m2gprobe && cd ~/m2g
Edit ~/m2g/Package.swift: add to targets: .executableTarget(name: "m2gprobe", dependencies: ["GorAVMetalPresenter", "GorAVSubtitles"], path: "Sources/m2gprobe")
cat > Sources/m2gprobe/main.swift <<'EOS'
@testable import GorAVMetalPresenter
import GorAVSubtitles; import AppKit
let v = MetalPresenterView(frame: NSRect(x: 0, y: 0, width: 1280, height: 720))
if CommandLine.arguments.contains("win") { let w = NSWindow(contentRect: v.frame, styleMask: [.titled], backing: .buffered, defer: true); w.contentView = v }
func fr() -> String { v.subviews.compactMap { $0 as? NSTextField }.map { "hidden=\($0.isHidden) \($0.frame)" }.joined(separator: " | ") }
func cue(_ l: [String]) -> SubtitleCue { SubtitleCue(index: 1, startSeconds: 0, endSeconds: 1, lines: l) }
let cases: [([String]?, [String]?)] = [([], nil), ([""], nil), (["a"], []), ([], ["a"]), (["a"], nil), (nil, nil)]
for (p, s) in cases { v.displayCues(primary: p.map(cue), secondary: s.map(cue)); let n0 = v.needsLayout, f0 = fr(); v.layoutSubtreeIfNeeded()
  print(p as Any, s as Any, "window=\(v.window != nil) needsLayout \(n0)->\(v.needsLayout)", "before:", f0, "after:", fr()) }
EOS
swift run -c debug m2gprobe > $OUT/M2g-before.txt 2>&1; swift run -c debug m2gprobe win > $OUT/M2g-before-win.txt 2>&1
Save: 6 lines per file. [R137] If every after frame is the zero rect and needsLayout stays true, layout did NOT run (the expected frames below then cannot appear); use the `win` file. Expect, if layout ran, from the source read (MetalPresenter.swift :57-62, :72-79, NOT_RUN): no refusal exists; each shown label has the fixed frame height 90 (x 24, width 1232; primary y 24, secondary y 606), so an empty cue draws a 90 pt dark empty box, and the nil rows are hidden. The program was written from the source and never compiled. Calling layoutSubtreeIfNeeded runs layout(), which also calls synchronizeDrawableGeometry (a Metal layer); if that needs a window or device, say so in the save file instead of changing the program. M3 does not apply to this copy (no setSubtitlePosition).

## M4 the in2-93 hunk, then M2 (and M2g) again. [R133] M2 and M3 on the archive copy; M2g on the gorav copy. Settles D4 and, with it, D1 option A or B.
cd ~/m2 && F=$(find Sources -name MetalPresenter.swift | head -1) && cp "$F" $OUT/MetalPresenter-archive.orig && (cd "$(dirname $F)" && patch -p1 --dry-run < $BRIDGE/returns/in2-93/PRESENTER-PROPOSED.diff && patch -p1 < $BRIDGE/returns/in2-93/PRESENTER-PROPOSED.diff)
swift run -c debug m2probe > $OUT/M2-M3-after.txt 2>&1; swift run -c debug m2probe win > $OUT/M2-M3-after-win.txt 2>&1; diff $OUT/M2-M3-before.txt $OUT/M2-M3-after.txt > $OUT/M4-diff.txt; diff $OUT/M2-M3-before-win.txt $OUT/M2-M3-after-win.txt > $OUT/M4-diff-win.txt
Gorav copy, the same way: apply the same diff inside ~/m2g (in2-98: it applies there with offset -36, 0 fuzz), run `swift run -c debug m2gprobe > $OUT/M2g-after.txt 2>&1; swift run -c debug m2gprobe win > $OUT/M2g-after-win.txt 2>&1` and diff each before file against its after file into $OUT/M4g-diff.txt and $OUT/M4g-diff-win.txt. Compare only files where layout ran (see M2). Expect for both copies (from the Linux model and the source, not run): rows ([], nil), ([], ["a"]) and, [R137] (in2-136) also (["a"], []) (the hunk hides a label whose lines are empty) no longer refuse (archive) or no longer show a box (gorav); ([""], nil) and blank strings follow M1. Compare with in2-96 option B (skip no-line cues upstream), which makes row 1 unreachable.

## M5 what the shell shows for a .vtt. Informs D6, D7, D5. Needs: the shell app (build it from $GORAV as you normally do).
mkdir ~/m5 && cd ~/m5 && cp <any short video> movie.mkv && printf 'WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nhello\n' > movie.vtt
By hand: open ~/m5/movie.mkv in the shell app and note whether any subtitle shows; then drop ~/m5/movie.vtt alone on the window. Save: what you saw (one sentence each) and every EmbeddedEvent printed through onEvent, look for .failed("subtitleSidecar:..."). [R133] That print is GorAVEmbeddedSession.swift:469 in the ARCHIVE copy (2ddfc14e) and :334 in the goreda/gorav copy (the number in2-99 uses); a product tree may differ again, so search the file for "subtitleSidecar:" instead of trusting a line number into $OUT/M5-shell.txt. Expect, from the code read: no event for the first case (.vtt is not discovered), and a refused drop for the second.

## M6 Darwin build and the existing programs. Gate for any wiring. Needs: Xcode.
rm -rf ~/m6 && cp -R $GORAV ~/m6 && cd ~/m6 && cp $BRIDGE/returns/in2-94/stack2/*.swift Sources/GorAVSubtitles/
for P in subtitle-srt-tests subtitle-ass-tests subtitle-track-tests subtitle-controller-tests subtitle-plan-tests vtt-parser-tests cue-output-tests; do swift build --product $P > $OUT/M6-build-$P.txt 2>&1; swift run $P > $OUT/M6-run-$P.txt 2>&1; echo "$P exit $?" >> $OUT/M6-exits.txt; done
Save: the 7 build and 7 run files and M6-exits.txt. Do this once with the files copied from stack 2 (above) and once without the cp line (plain package). The tools version of the package is 5.9 (Swift 5 mode), so the Swift 6 test edits of in2-103 are not needed. vtt-parser-tests and cue-output-tests will FAIL on missing fixture dirs (kits/vtt-fixtures, kits/sidecar-fixtures, kits/cue-batch-fixtures): that is expected, not a Mac result (in2-95); count PASS lines only. The symlink and FIFO rows (B-AUTOLOAD-FILE, in2-103) ran on Linux only: note their result on Mac.
Not compiled or run by the lab: the `win` variant is written from NSWindow init(contentRect:styleMask:backing:defer:) (public docs); the window is not shown, so whether a never-shown window triggers layout is unverified (NOT_RUN, prerequisite a Mac). Send back: $OUT as one tgz. No audio, no product source copies.
