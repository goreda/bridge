# in2-130: Mac commands for M0 and M1 to M6 (M0 = id check, first). Bridge last read 10:14 UTC Dec 9 (tip 54bba67e). Lab: in2.
Plan only. EXECUTED on Linux (Swift 6.0.3, this box): the M0 recipe, built and run, output below. NOT_RUN everywhere else: M1 to M6 need a Mac with Xcode (AppKit, macOS target, the gorav package). The M1 to M4 code is the in2-102 code, written from a source read and never compiled; if the compiler objects, adjust names and say so in the save file.
Setup, once: `export BRIDGE=~/bridge GORAV=<path to your gorav package> OUT=~/returns-from-mac; mkdir -p $OUT; git clone https://github.com/goreda/bridge.git $BRIDGE` (or `git -C $BRIDGE pull`). Work in scratch copies, never in the product tree. First save: `sw_vers > $OUT/00-versions.txt; xcodebuild -version >> $OUT/00-versions.txt; swift --version >> $OUT/00-versions.txt`.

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

## M2 real presenter view with an empty cue, then M3 position change. Settles D4. Needs: debug build of GorAVMetalPresenter.
rm -rf ~/m2 && cp -R $GORAV ~/m2 && mkdir -p ~/m2/Sources/m2probe && cd ~/m2
Edit ~/m2/Package.swift: add to targets: .executableTarget(name: "m2probe", dependencies: ["GorAVMetalPresenter", "GorAVSubtitles"], path: "Sources/m2probe")
cat > Sources/m2probe/main.swift <<'EOS'
@testable import GorAVMetalPresenter
import GorAVSubtitles; import AppKit
let v = MetalPresenterView(frame: NSRect(x: 0, y: 0, width: 1280, height: 720)); v.subtitleVideoRect = { v.bounds }
func cue(_ l: [String]) -> SubtitleCue { SubtitleCue(index: 1, startSeconds: 0, endSeconds: 1, lines: l) }
let cases: [([String]?, [String]?)] = [([], nil), ([""], nil), (["a"], []), ([], ["a"]), (["a"], nil), (["", ""], nil)]
for (p, s) in cases { v.displayCues(primary: p.map(cue), secondary: s.map(cue)); v.layoutSubtreeIfNeeded()
  print(p, s as Any, "refused:", v.subtitleLayoutRefused, v.subviews.compactMap { $0 as? NSTextField }.map { "hidden=\($0.isHidden) \($0.frame)" }) }
v.displayCues(primary: cue([]), secondary: nil); print("M3 empty", v.setSubtitlePosition(50))
v.displayCues(primary: cue(["a"]), secondary: cue([])); print("M3 a+empty", v.setSubtitlePosition(50))
EOS
swift run -c debug m2probe > $OUT/M2-M3-before.txt 2>&1
Save: 6 refusal lines plus 2 Bool lines. Read: refused true on row 1 or 3 confirms the pair refusal; false in an M3 line means the user gets unsupportedCommand while an empty cue shows. Also run it once on the second copy of the presenter (the archive copy has the guard, the gorav copy has none, in2-98).

## M4 the in2-93 hunk, then M2 and M3 again. Settles D4 and, with it, D1 option A or B.
cd ~/m2 && F=$(find Sources -name MetalPresenter.swift | head -1) && cp "$F" $OUT/MetalPresenter.orig && (cd "$(dirname $F)" && patch -p1 --dry-run < $BRIDGE/returns/in2-93/PRESENTER-PROPOSED.diff && patch -p1 < $BRIDGE/returns/in2-93/PRESENTER-PROPOSED.diff)
swift run -c debug m2probe > $OUT/M2-M3-after.txt 2>&1; diff $OUT/M2-M3-before.txt $OUT/M2-M3-after.txt > $OUT/M4-diff.txt
Expect (from the Linux model, not run): rows ([], nil) and ([], ["a"]) no longer refuse; ([""], nil) and blank strings follow M1. Compare with in2-96 option B (skip no-line cues upstream), which makes row 1 unreachable.

## M5 what the shell shows for a .vtt. Informs D6, D7, D5. Needs: the shell app (build it from $GORAV as you normally do).
mkdir ~/m5 && cd ~/m5 && cp <any short video> movie.mkv && printf 'WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nhello\n' > movie.vtt
By hand: open ~/m5/movie.mkv in the shell app and note whether any subtitle shows; then drop ~/m5/movie.vtt alone on the window. Save: what you saw (one sentence each) and every EmbeddedEvent printed through onEvent, look for .failed("subtitleSidecar:...") (GorAVEmbeddedSession.swift:469) into $OUT/M5-shell.txt. Expect, from the code read: no event for the first case (.vtt is not discovered), and a refused drop for the second.

## M6 Darwin build and the existing programs. Gate for any wiring. Needs: Xcode.
rm -rf ~/m6 && cp -R $GORAV ~/m6 && cd ~/m6 && cp $BRIDGE/returns/in2-94/stack2/*.swift Sources/GorAVSubtitles/
for P in subtitle-srt-tests subtitle-ass-tests subtitle-track-tests subtitle-controller-tests subtitle-plan-tests vtt-parser-tests cue-output-tests; do swift build --product $P > $OUT/M6-build-$P.txt 2>&1; swift run $P > $OUT/M6-run-$P.txt 2>&1; echo "$P exit $?" >> $OUT/M6-exits.txt; done
Save: the 7 build and 7 run files and M6-exits.txt. Do this once with the files copied from stack 2 (above) and once without the cp line (plain package). The tools version of the package is 5.9 (Swift 5 mode), so the Swift 6 test edits of in2-103 are not needed. vtt-parser-tests and cue-output-tests will FAIL on missing fixture dirs (kits/vtt-fixtures, kits/sidecar-fixtures, kits/cue-batch-fixtures): that is expected, not a Mac result (in2-95); count PASS lines only. The symlink and FIFO rows (B-AUTOLOAD-FILE, in2-103) ran on Linux only: note their result on Mac.
Send back: $OUT as one tgz. No audio, no product source copies.
