# 1ns-228 CONF-global-sub-color: the counting runner (re-cut of 1ns-214 v3's evidence)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0105. This re-cuts 1ns-214 v3's evidence, not its product work.

## What happened to 214 v3

The 01:00 run came back with the base red exactly as predicted and the card run uncountable: module rc=0, test compiles, run rc=0, last line a bare `ALL_CHECKS_PASS`, `PASS lines 0`. The file makes 64 check-like calls through a helper that logs only failures, so the run counted none of them. The product file is kept as returned: `files/ASSParser.swift`, sha256 `094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37`.

## What to build

Rewrite `ASSTests.swift` to the counting rule in `packets/dia-20261211-0105/COUNTING-RUNNER.md`. Same checks, same messages, same values, counted; `ALL_CHECKS_PASS n=<count>` on success; exit 1 when the count is zero. The product file is not edited.

## Done means

- **Card run:** the rewritten test against `files/ASSParser.swift` (`094c5019`): `ALL_CHECKS_PASS n=<count>`, exit 0, count at least as many as the check-like calls the file makes.
- **Base run:** the same rewritten test against `files/base-ASSParser.swift` (`855f9574`): the expected red is `cannot find 'SubtitleColour' in scope`, at the card's test `:148`, `:149`, `:150` on the run already observed. Do not run `files/base-ASSTests.swift` (`e2583c83`) against the base product: it compiles and passes and proves nothing; it ships for reference only.
- State the sha256 of every file in the module glob, in both runs, and paste both runs' full output and exit codes.
- One line in the README for the LEDGER row `CONF-global-sub-color`: the row id, the product sha the counted run used, and the run's count. The desk fills the evidence field from that line; do not edit LEDGER.tsv.

LIGHT: no macOS run. The row has no product caller in the module yet, so the call-site statement is "no caller yet, NOT_RUN", not a diff.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted.

Return the whole rewritten `ASSTests.swift`, the product file you built against (unchanged), the base export, and a README with both runs.

## Run command

`packets/dia-20261211-0040/RUN-COMMAND.md`: step 0 `mkdir -p .build`, the module line with the card's returned file in the glob, both runner shapes (`@main` here, so `-parse-as-library`).

waiting on: nothing; cut-ready 2026-12-11 01:03 UTC.
