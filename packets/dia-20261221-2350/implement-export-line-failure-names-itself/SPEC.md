# implement-export-line-failure-names-itself

Project: gorav. Kind: implement.
Base: gorav d323efd5
File: `Sources/GorAVPlaybackCore/TimingLedger.swift`, 780 lines, 38,385 bytes, sha256 `cfbcffdee47c245f98d0a6f203004df08c494bdf0ad17000bf562cecfaa77b16`.

One claim: when an event's JSONL line cannot be built, the export says so in its own receipt field. Today it says the
opposite - the loop breaks on a nil line (`:254`), `written < evs.count` is true (`:259`), and the receipt records
`lastExportTruncated` (`:264`), the field a small `maxBytes` sets. The reader of the receipt cannot tell a 750 KB budget
from one unbuildable event, and the events after it are dropped without a name for the cause.

The change:

- `ExportLineOutcome` names what stopped a line: `.line(String)`, `.encodeFailed`, `.utf8Failed`, and
  `TimingLedger.exportLine(_:encoder:)` is the builder the tests bind directly.
- `lastExportLineFailed` is a third public receipt field, reset with the other two at the top of `jsonLines`.
- The loop records why it stopped: `stoppedOnLineFailure` is set where the line could not be built, and the receipt
  branch sets `lastExportLineFailed` in that case and `lastExportTruncated` in the budget case - never both.
- The truncation marker, the budget subtraction and the two existing receipt fields are unchanged.

The tests the card owes, five cases in `files/witness/main.swift`: an encodable value builds its line; a throwing value
names the encode failure; a clean export sets no failure receipt; a budget smaller than the header sets the header
receipt and neither of the other two; an unbuildable line sets `lastExportLineFailed` and leaves `lastExportTruncated`
false.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - 6 checks, the carried slice pinned, red on the added group and green on the preserved group, the candidate green on both, and each arm red on its own group only; the lab's patch lands with its own five-case witness and one LEDGER row.
