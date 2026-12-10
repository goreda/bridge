# in2-182 check-decls.py: a whole-tree declaration check for duplicates and missing declarations

Issued by goreda 2026-12-10 13:18 +03, block dia-20261210-1315 C5, from the architect's spec of 2026-12-10 09:52 passed through the owner. Owner: in2tinct. Gate: LIGHT. Linux is enough; there is no macOS run, because this card does not touch Swift source.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245. Issued under block dia-20261210-1315.

Target files, all new: `scripts/check-decls.py`, `scripts/tests/test_check_decls.py`, fixtures under `scripts/tests/fixtures/decls/`, and `scripts/__init__.py` / `scripts/tests/__init__.py` only if the unittest module path below needs them. Python 3 standard library only. No Swift file changes.

Base: goreda/gorav main, read 2026-12-10 12:55 +03 (tip 5cb5d9a). This card creates files, so there is no base copy to diff; if `architecture.py`, `delivery.tsv`, `manifest.tsv` or the `arch-check` entry point are not where the spec expects them, say so in the return and name the paths you did find. The architect does not hold the entry-point path: you name it.

Item:
- Call site: from the repository root, `python3 scripts/check-decls.py --dup` and `python3 scripts/check-decls.py --missing`. Also wired as one step into the entry point that runs `arch-check --integrity-only` today; name that entry point as file:line in the commit message and in the return.
- First push is report mode: it prints the verdict and does not fail the gate. After the tree is cleaned, or after the architect rules on the remaining hits, a second push makes it blocking. Do not make it blocking now.
- No network at any point. The only subprocess is `swift package dump-package`, run with `shell=False`.
- Because these are new files, the `delivery.tsv` and `manifest.tsv` rows are produced by `architecture.py --emit` in a clean full clone, in the same commit. No hand edits to either tsv.
- Mode DUP: from `dump-package`, per target, the top-level type, typealias, protocol, enum case and free function declarations with their signature. The same name twice in the same target, across files included, is a violation reported with both file:line. Mutually exclusive platform `#if` pairs are listed as "guarded pair, not duplicate". Also duplicate target names and duplicate dependency lines in Package.swift.
- Mode MISSING, two parts with honest scope. (a) For every target that compiles on the Linux host, MISSING is the build result: print the host, the prefix, a clean scratch path and the full command. (b) For macOS-only targets (`GorAVEmbeddedShell`, `GorAVMetalPresenter`, part of `GorAVMacShell`) only one narrow class: type names used as `Name(` or `Name.` that never appear anywhere in the tree and are not in a declared system-framework allowlist; every such row is labelled `NOT BUILT, heuristic`. Make no claim beyond that class.
- Output: one line per target, a PASS/FAIL line at the end, and exit codes in the style of the receiver script: an unresolved hit drops the gate, and a whitelist entry is single-site and carries its reason.

Done: `python3 -m unittest scripts.tests.test_check_decls -v` exits 0, then four mutation fixtures are pasted, each with a non-zero exit code and its expected violation line: an added duplicate struct, a duplicate function signature, a duplicate dependency line in Package.swift, and a missing type name used in a macOS-only file. Then both modes are run against the gorav main tip, with the sha and the hit counts pasted; any hit that exists on main today is filed as a finding in the return and is not fixed in this card.

Secret scan, pasted with exit codes, not claimed: scanning the new file for key, secret, token, password and private-key markers gives 0 lines; `urllib`, `socket`, `http`, `requests` and `ssl` imports return empty; `shell=True` count is 0; the attribution guard grep, the five-word pattern from the provenance line unchanged: `grep -c "Full run requested by architect"` is 0 in the new file and in the two tsv diffs.

Rules: touch only the new files named above, plus the one entry-point line you name. No Swift source, no Package.swift target change beyond the tsv rows `architecture.py --emit` produces, no network, no new dependency outside the Python standard library. If a step cannot be done without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.

Destination: team 2 / goreda-gorav. These are files at the gorav repository root, so they land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-182/ with the whole new files, the fixtures, the pasted runs (unittest, the four mutations, both modes against the tip), the named entry point as file:line, and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Python 3.

## REVISE 2026-12-10 14:25: one line in the summary, one rule for counts

1. The summary line prints the coverage split, in this shape: `PASS: 0 unresolved | DUP 120 targets | MISSING 63 built, 57 not built, root CFFmpeg`. The reason: `missing-clean.log` prints `PASS: 0 unresolved item(s)` while 57 of 120 targets are NOT BUILT with `no heuristic claim`, because CFFmpeg does not build on that host. A PASS printed over half a tree reads as full coverage later, and that is the same shape as a red baseline whose number shrinks as blocking checks stop running. One line, printed by the tool itself, not in the README.
2. A unit-test count travels only with the test file in the return. The desk re-ran yours (16 tests, OK, exit 0) because the file is in the return; a count whose file is not in the return does not go on the row.

Everything else in the return is accepted as delivered: the tool, the seven fixture trees, the four mutation logs and the carried-defect fix.
