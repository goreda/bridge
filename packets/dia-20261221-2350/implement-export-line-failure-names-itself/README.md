# implement-export-line-failure-names-itself

Project: gorav. Kind: implement.
Base: gorav d323efd5

A line that cannot be built stops the export and the receipt calls it a budget truncation. This card gives it its own
name: `lastExportLineFailed`, set from a `stoppedOnLineFailure` flag the loop raises where the line failed, with
`lastExportTruncated` left to the budget case. `ExportLineOutcome` names the two builder failures, and
`TimingLedger.exportLine(_:encoder:)` is the surface the five-case witness binds.

The desk's candidate is a reference, not the lab's patch: the lab writes its own against the SPEC, its own candidate and
its own tests. The desk wrapper, the real module build and the product runtime are NOT_RUN here.

Checks: 6 (`bash run.sh`). Fields the claim turns on: `lastExportLineFailed`, `lastExportTruncated`,
`stoppedOnLineFailure`, `ExportLineOutcome` - `files/claim-fields.txt`, read by `files/check.py`.
