# implement-present-record-refusal-names-its-reason

Project: gorav. Kind: change.

Base: gorav ed616158

The ask, from the caller chain the engine architect supplied at the cut. `PhotonPresentedRecordQuery.confirm` answers one
`Bool`, and six distinct refusals all come back as the same `false`. In the carried file (479 lines, sha256 in
`files/pins.tsv`) the entry point is `:464`, and the refusals are:

| line | the refusal | answer |
| --- | --- | --- |
| `:466` | no record for this exact surface identity | `false` |
| `:469` | a matching record with no recorded rational, or a denominator that is not positive | `false` |
| `:470` | two matching records with different rationals (a conflict, never resolved by picking one) | `false` |
| `:474` | no matching record that was submitted, completed, called back OK and stayed unerrored | `false` |
| `:477` | the rational or the requested pts overflowed the multiplication | `false` |
| `:477` | the recorded rational does not equal `ptsUs` | `false` |

`:473` (`guard let (n, d) = seen else { return false }`) cannot fire on its own: the loop above it returns on a missing
rational, so a non-empty `matches` always leaves `seen` set. It is carried as the same refusal, not as a seventh one.

The caller chain, quoted from the regions supplied with this cut (region digests in `files/pins.tsv`; the caller bytes are
not shipped in this packet, and the desk did not read the product tree):

- `Sources/GorAVMetalPresenter/core/MetalRenderer.swift:1465-1485` (21 lines, 1820 B, sha256 `2234583cfb73fa4433c6a7d44210c099c1e549f941ce4fd56bea9299302cdf90`), the whole body of the renderer's own present-record query:
  ```
      func confirmPresented(identity: PhotonExportFrameIdentity, ptsUs: Int64) -> Bool {
          PhotonPresentedRecordQuery.confirm(records: presentedFrameRecordsSnapshot(), identity: identity, ptsUs: ptsUs)
      }
  ```
- `Sources/GorAVMetalPresenter/core/PhotonExportReadbackBinding.swift:290-300` (11 lines, 629 B, sha256 `910d79e65913d09683120a9ee0d9395d80ce9a87737c57ef7e65bf7a96648b69`), the closure handed to the host's export readback handle, `:296`:
  ```
              confirmPresented: { self.confirmPresented(identity: $0, ptsUs: $1) },
  ```
- `Sources/photon-export-binding-tests/main.swift:907`, a test helper (file:line only; its bytes were not supplied).

So the chain is host -> `handle.confirmPresented` -> `MetalRenderer.confirmPresented` -> `PhotonPresentedRecordQuery.confirm`,
and the renderer's side is a one-line pass-through: the decision, and the refusal, are made in this file.

Out of scope, named so it is not read as a gap: `presentedFrameRecordsSnapshot()` copies the records under the renderer lock
and the decision is taken outside it. That locking behaviour is not this card's subject and no check here measures it.

Pre-check, as each cut carries one: the property is not in the base. The bytes the tree carries today answer `false` at
`:466`, `:469`, `:470`, `:474` and `:477` with nothing that says which of the six was taken, and the file declares no type
that could carry a reason.

## What the change must do

1. The decision is available with its refusal named: one value per refusal above, pairwise distinct, so a caller can tell
   "no record" from "conflicting PTS" from "the rational does not equal the requested pts".
2. The accepted case is reported as its own value, with no refusal attached.
3. The shipped `confirm(records:identity:ptsUs:) -> Bool` keeps its signature and its answers: `true` on the accepted case,
   `false` on every one of the six refusals, and `false` for a record that carries another identity.

## What it must not break

Every byte of the file outside the query region (lines 1-436) stays identical to the carried file, and `confirm`'s shipped
signature stays as it is: this card adds a way to read the decision, it does not remove or narrow the shipped API.

## The package

`files/slices/PhotonExportReadbackCore.swift` is the file the tree carries, byte-identical to it (479 lines, sha256 in
`files/pins.tsv`). `files/candidate/PhotonExportReadbackCore.swift` is the desk's reference candidate: the same file with a
`PhotonPresentedRecordRefusal`, a `PhotonPresentedRecordVerdict`, a `verdict(records:identity:ptsUs:)` that returns the named
decision, and `confirm` reduced to `verdict(...) == .confirmed`. It is not the lab's patch; it exists so the checks are known
passable and so the arms derive from a file that passes. `files/witness/cand/main.swift` with `files/witness/FrameIdentity.swift`
compiles the query region (line 437 to the end of the file it is given) against a stub frame identity and prints five named
witnesses; `files/witness/base/main.swift` prints the base's own answers, with the two added checks red by construction
because the base has no verdict to name. `files/check.py` measures the three text properties (the reason type and its six
cases, the bytes outside the region, the shipped signature). `files/fixture/arm1` reports every refusal as `noRecord`;
`files/fixture/arm2` answers `true` on the overflow refusal; `files/fixture/arm3` refuses the accepted case.
`files/arms.tsv` names the check each arm breaks, and `run.sh` requires each arm to break that one and nothing else.

## What the lab owes

A patch applicable to `ed616158` - a patch that lands where these line numbers have moved rebases them and says so - a
candidate of its own, the three negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the candidate passes every check and all five witnesses, the carried base fails all three added checks - two compiled witnesses by construction, because the verdict API does not exist, and one source check by running - and no preservation check, and each arm shows its own diagnosis and nothing else; the lab's patch lands on `ed616158` with its LEDGER row.
