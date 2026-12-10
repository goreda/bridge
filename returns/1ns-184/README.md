# 1ns-184 return: lab-made fixtures for vtt-parser-tests (lab 1ns)

Tree used: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Pack: kits/vtt-fixtures/ (35 manifest rows + expect.tsv). Copy to ./kits/vtt-fixtures of the gorav tree
or point VTT_FIXTURES at it. All text invented (lab Turkish words, no film/show/person, no licensed text).
Every expectation derived from Sources/GorAVSubtitles/VTTParser.swift; NOT_RUN until in2 runs the target.

Test source lines that read the pack (Sources/vtt-parser-tests/main.swift):
- expect.tsv manifest: :50 (dir), :56-70 (rows, >= 30 check :68).
- ok-basic.vtt: :73-82. Layout: cue1 1.0-3.0 line:90% id nil, cue2 no settings; per parseTiming :289,
  parseSettings line:percent :344-346.
- ok-header-text-notes-style.vtt: :84-92. Blocks: header :147-151, NOTE :170-174, bare STYLE :175-179,
  identifier rule :193-196, timingLine == 11 by construction (id line 10, timing line 11).
- ok-settings-permutations.vtt: :94-102. Region parse :385-413 (anchor :380-383); settings
  vertical/line/position/size/align/region :333-369; tab-separated tokens via tokens() :276-286.
- ok-overlap.vtt: :104-107 (file order kept, parseDocument :201-203).
- ok-unicode-turkish.vtt: :109-114 (scalar comparison, no case folding; splitLines :226-255).
- ok-crlf-bom.vtt: :116-118 (BOM strip :228, CR/LF/CRLF :239-247).
- ok-whitespace-line-is-text.vtt: :120-122 (blank means EMPTY, :162,:167).
- ok-note-lowercase-is-cue-id.vtt: :124-126 (isKeyword case/word bound :261-266).
- ok-style-region-heads-exact.vtt: :166-170 (head == "STYLE"/"REGION" alone :175,:181).
- err-*.vtt rows: error sites :143-146 (signature), :149 (badHeader), :197 (badTimingLine),
  :292-294 (badTimestamp/endNotAfterStart), :198 (missingText), :199-200 (textContainsArrow),
  :171-172 (noteContainsArrow), :176/:182 (misplacedBlock), :332-369 (settings), :385-413 (regions).
Nothing was left underivable; no expectation was guessed.
