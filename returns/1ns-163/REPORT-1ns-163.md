# 1ns-163 REPORT: second reader of in2-137. Bridge HEAD 92ac4fd5. TASK sha f4cb7e8c (1277 B). Lab 1ns.
Read-and-compare only. EXECUTED: sha256sum -c, file reads, greps, section diffs of in2-137 vs in2-133, one snapshot source read (GorAVEmbeddedSession.swift), four public AppKit doc page fetches. NOT_RUN (prerequisite a Mac): every build, run and patch in the sheet; the card asks for reading only.

## (a) sha256sum -c
| return | files | result |
| --- | --- | --- |
| in2-137 | 2 | OK |

MAC-COMMANDS-in2-137.md and README.txt, checked against SHA256SUMS from the worktree at 92ac4fd5. 2/2 OK.

## (b) the reissued M2/M3/M4/M2g vs the presenter sources
| # | claim in the sheet | evidence | verdict |
| --- | --- | --- | --- |
| 1 | displayCues marks the view for layout | A:96 and G:62 set needsLayout = true (direct read of returns/in2-98/MetalPresenter-archive-LATEST.swift and MetalPresenter-gorav-LATEST.swift) | ok |
| 2 | M3: setSubtitlePosition -> Bool; false becomes unsupportedCommand("subtitle position or measured layout unavailable") | A:157 returns Bool; EmbeddedSession :448-450 returns .unsupportedCommand(...) on false. Provenance note: GorAVEmbeddedSession.swift is not part of the in2-98 return; the citation resolves through bridge snapshot a8153e1a (archive/gor/Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift, lines 448-450 confirmed verbatim) | ok |
| 3 | M2g expected frames: x 24, width 1232, height 90, primary y 24, secondary y 606 | G:75-78 fixed frames; 606 = max(24, 720-114) | ok |
| 4 | archive copy: subtitleVideoRect :69 (internal), subtitleLayoutRefused :71 private(set) | direct read; matches in2-136 rows 1-17 | ok |

Window option and printed lines vs the public AppKit pages:
| # | API the sheet relies on | doc check | verdict |
| --- | --- | --- | --- |
| 1 | NSWindow init(contentRect:styleMask:backing:defer:) | public initializer (developer.apple.com/documentation/appkit/nswindow/init(contentrect:stylemask:backing:defer:)) | ok |
| 2 | w.contentView = v | var contentView: NSView? { get set }; the doc adds that the view is resized to fit the content area (contentRect == v.frame here, so no size change) | ok |
| 3 | v.needsLayout | var needsLayout: Bool { get set }, macOS 10.7+ | ok |
| 4 | v.window != nil | unowned var window: NSWindow? { get }, nil when the view is in no window; window=false in the plain file and true in the win file are the correct expectations | ok |

Judgment (can the printed lines show what the notes claim): yes. displayCues sets needsLayout (source-confirmed), so a true->false transition across layoutSubtreeIfNeeded(), or any frame change between the before and after prints, is evidence layout ran; all-zero after frames with needsLayout stuck true is evidence it did not. The save notes read exactly that, and they correctly refuse to treat refused:false as "no refusal" in the no-layout case. The win file is the fallback for that case; its one residual is declared by the return itself: whether a never-shown deferred window triggers layout is unverified (NOT_RUN), and the win variant is written from the public initializer only.

## (c) M0/M1/M5/M6 vs in2-133
| section | result |
| --- | --- |
| M0 | byte-identical |
| M1 | byte-identical |
| M5 | byte-identical |
| M6 | commands byte-identical; the final Send-back line gains the NOT_RUN disclaimer about the win variant. "Unchanged" holds for what runs on the Mac; the note line differs. |

Full-file diff: the only other changes are the reissue banner and the declared [R137] edits in M2, M2g and M4 (win variant, before/after prints, the (["a"], []) row from in2-136 added to M4's expect text). No undeclared changes.

## (d) omissions
1. in2-136 gap 2 (convertToBacking without a window undocumented, unverified) is not addressed anywhere in in2-137; the win variant does not test it either. Still open.
2. in2-136's Result line says "Three gaps" but only two are written; the third never materialized. in2-137 closes gap 1 only and does not mention the missing third. Carried over from 1ns-162 (d)1.
3. M5 still says "build it from $GORAV as you normally do"; the shell-app build is unspecified on the bridge. Carried over from 1ns-162 (d)2.
4. Minor: M6's note line changed vs in2-133 (disclaimer added), so "M0/M1/M5/M6 unchanged" is exact for M0/M1/M5 and commands-only for M6.
5. Declared, not omitted: never-shown-window layout is unverified (footer and README both say NOT_RUN).

Verdict: the reissue holds up. Every probe name, access level and signature the sheet uses exists as written in the two presenter sources or the snapshot session source; the four AppKit APIs check out on the public pages; the printed lines plus the win option can show what the save notes claim; M0/M1/M5 are untouched and M6's commands are untouched; the open items are the carried-over ones above.
