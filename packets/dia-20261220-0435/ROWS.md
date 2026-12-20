# Three more rows, one claim each, no Swift

| row | project | the one claim | green | pin candidate |
| --- | --- | --- | --- | --- |
| `gorav-named-type-lines` | gorav | The six outcome/refusal names MAIN-SHA.txt places on six lines of PlaybackCore.swift are declared on those lines. | `LINES_OK 6/6`, exit 0 | `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/PlaybackCore.swift:116` anchor `public enum SeekBarrierOutcome` |
| `gorav-return-shape` | gorav | The two declarations MAIN-SHA.txt calls bare-Bool (replaceVideoSource at 823, commitFrame at 468) still declare `-> Bool`. | `SHAPE_OK 2/2`, exit 0 | `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/PlaybackCore.swift:823` anchor `public func replaceVideoSource` |
| `middots-short-ref` | middots | The `short:` field MAIN-SHA.txt prints is the prefix of the capture ref printed beside it. | `SHORT_OK`, exit 0 | `snapshots/middots-lane1-6db9794/MAIN-SHA.txt:2` anchor `short: 6db9794` |

All three run on `python3` (3.8+) and POSIX shell only; each was run green and red before this page was sent.
