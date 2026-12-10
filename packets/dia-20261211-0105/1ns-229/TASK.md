# 1ns-229 CONF-global-sub-border-color: the counting runner (re-cut of 1ns-215 v2's evidence)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0105. This re-cuts 1ns-215 v2's evidence, not its product work.

## What happened to 215 v2

The 01:00 run came back with the base red at the next member and the card run uncountable: module rc=0, run rc=0, a bare `ALL_CHECKS_PASS`, `PASS lines 0`. The file makes 75 check-like calls through a helper that logs only failures. The product file is kept as returned: `files/ASSParser.swift`, sha256 `82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23`.

## What to build

Rewrite `ASSTests.swift` to the counting rule in `packets/dia-20261211-0105/COUNTING-RUNNER.md`. Same checks, same messages, same values, counted; `ALL_CHECKS_PASS n=<count>` on success; exit 1 when the count is zero. The product file is not edited.

## Done means

- **Card run:** the rewritten test against `files/ASSParser.swift` (`82549e21`): `ALL_CHECKS_PASS n=<count>`, exit 0.
- **Base run:** the same rewritten test against `files/base-ASSParser.swift` (`094c5019`, which is 214 v3's output). The expected red is **not** `SubtitleColour`, which the base carries: it is `value of type 'ASSParser.Style' has no member 'borderColour'` at `:189` and `type 'ASSParser' has no member 'resolveBorderColour'` at `:194`. Predict it that way in the README before you run it.
- **The chain run:** the rewritten test of card 1ns-228 (`files/card-228-ASSTests.swift`, sha256 `e2583c83`) against **this** card's product file (`82549e21`), because 229's file is a superset of 228's and integration applies 213 → 214 → 215 in that order. Paste the result. If it fails, say so plainly: the desk needs that chain fact before it integrates, and it is not a defect in this card.
- State the sha256 of every file in the module glob, in every run, and paste each run's full output and exit code.
- One line in the README for the LEDGER row `CONF-global-sub-border-color`: the row id, the product sha the counted run used, and the run's count. The desk fills the evidence field from that line; do not edit LEDGER.tsv.

LIGHT: no macOS run. The row has no product caller in the module yet, so the call-site statement is "no caller yet, NOT_RUN", not a diff.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted.

Return the whole rewritten `ASSTests.swift`, the product file you built against (unchanged), the base export, and a README with all three runs.

## Run command

`packets/dia-20261211-0040/RUN-COMMAND.md`: step 0 `mkdir -p .build`, the module line with the card's returned file in the glob, both runner shapes (`@main` here, so `-parse-as-library`).

waiting on: nothing; cut-ready 2026-12-11 01:03 UTC.
