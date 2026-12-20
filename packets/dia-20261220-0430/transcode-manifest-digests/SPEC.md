# transcode-manifest-digests (revision 2)
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: transcode. One claim: transcode's tree carries a file manifest whose two digests describe the
files they sit on, and that manifest verifies itself.

## Status: pin owed, and the second branch is the one that applies

No transcode tree is on the bridge, so no pin is invented. The desk's check found that transcode has no
`FILES.tsv` digest manifest at all, which is the SPEC's second branch: the card does not verify a manifest
that exists, it ships the writer that produces one from the tree and the checker that then verifies it.
When transcode's tree arrives, the same `run.sh` takes it as `$1` and the fixture stops being a stand-in.

## The gap

A tree with no manifest has no record of what its bytes were at the moment someone reasoned about them.
Every later claim about a transcode file ("this file has this function", "this constant is absent") is then
unpinned: there is nothing to recompute against, so drift is invisible. The card makes the record exist and
makes it checkable in one step.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Writer: `python3 files/write-manifest.py <tree>` -> `WROTE <path> <n> row(s)`, exit 0. It skips
  `FILES.tsv` itself and `tools/`, and writes `path, bytes, sha256, git_blob`.
- Roundtrip: the manifest it just wrote verifies against the same tree -> `DIGESTS_OK <n>/<n>`, exit 0.
- Idempotence: a second writer run is byte-identical to the first (`cmp`), so the record is stable.
- Red: one byte appended to a listed file after the manifest was written -> `sha256 mismatch <path>` and
  `git_blob mismatch <path> manifest=<sha1> computed=<sha1>`, `DIGESTS_FAIL <n-1>/<n>`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, and prints for every case the captured lines and the exit status.
- The checker accepts either digest column naming (`content_sha256`/`sha256`, `git_blob`/`git_blob_sha1`),
  because transcode's schema is not known until its tree is.

## Pin candidate

Owed by ops: the transcode tree (or its ref and capture), plus one listed file to pin as the red arm's target.
