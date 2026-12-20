# Six rows, one claim each, no Swift anywhere

Four are measurable from the bridge today and are packaged here with their checkers, both arms run.
Two are owed a pin: no kni or transcode tree is on the bridge, so their claim and arms are fixed and the
pin comes from ops. Nothing here invents a line number.

| row | project | the one claim | green | pin candidate |
| --- | --- | --- | --- | --- |
| `gorav-two-digests` | gorav | In every row of the closure's FILES.tsv, both digests (`sha256` and `git_blob_sha1`) describe the file that row names. | `DIGESTS_OK 149/149`, exit 0 | `snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:6` anchor `Sources/GorAVCore/Boundary.swift` |
| `gorav-import-closure` | gorav | Every `import GorAV...` in the closure names a module directory the closure actually contains. | `IMPORTS_OK 146 files, 0 unknown project module(s)`, exit 0 | `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/PlaybackCore.swift:11` anchor `import GorAVCore` |
| `middots-line-counts` | middots | The `lines` column of FILES.tsv is the newline count of the file it sits beside. | `LINES_OK 8/8`, exit 0 | `snapshots/middots-lane1-6db9794/FILES.tsv:2` anchor `account.js` |
| `middots-two-digests` | middots | In every row of FILES.tsv, both `content_sha256` and `git_blob` describe the file that row names. | `DIGESTS_OK 8/8`, exit 0 | `snapshots/middots-lane1-6db9794/FILES.tsv:3` anchor `app.js` |
| `kni-absent-identifier-claim` | kni | The identifier a kni card's gap rests on is still absent from kni's landed bytes. | python3 files/check-named-absences.py <kni tree> -> `ABSENT_OK <n>/<n>`, exit 0 | owed by ops |
| `transcode-manifest-digests` | transcode | In transcode's file manifest, both digests of a row describe the file that row names. | `DIGESTS_OK <n>/<n>`, exit 0 | owed by ops |

Every row runs on `python3` (3.8+) and POSIX shell only.
