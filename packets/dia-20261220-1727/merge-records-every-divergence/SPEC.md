# merge-records-every-divergence

Project: middots. Kind: measure.

One claim: the three-way merge records every divergence it resolves and keeps the edit while it does. `state-merge.js` pushes a
conflict at five sites - `:57` (both sides edited the same version, the local text is kept as its own version), `:74` and `:78`
(one side deleted what the other edited, in the versioned path), `:203` and `:207` (the same two cases in the piece path). The
kinds are three: `same-version-edited` once, `remote-removed-local-edited` twice and `local-removed-remote-edited` twice. At each
site the edit is pushed before the conflict is recorded, so the merge reports what it kept rather than what it dropped.

| what | value |
| --- | --- |
| conflict sites | 5, at `:57`, `:74`, `:78`, `:203`, `:207` |
| distinct kinds | 3 |
| edit kept at the site | yes, at all five |
| silent drops | 0 |

## What this card does not say

It does not say the merge is correct: recording a conflict is not resolving it, and this card does not check that the kept
version is the right one. It says the merge never resolves a divergence by discarding a side without saying so, which is the
property a caller needs before it treats an empty `conflicts[]` as agreement.

The file ships whole (213 lines). Reverse arms in `files/arms.tsv`: `arm1` removes one conflict push, `arm2` renames a kind.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
