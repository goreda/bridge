# 1ns-217 Callerless returns: the triage table, read-only

Issued by goreda 2026-12-10 13:18 +03, block dia-20261210-1315 B4, from the architect's spec of 2026-12-10 09:52 passed through the owner. Owner: 1nstinct. Gate: LIGHT. Linux is enough; there is no macOS run, because this card touches no product code.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245. Issued under block dia-20261210-1315.

Target file, new: `docs/gorav/callerless-triage.tsv`, one table, exactly 17 data rows. If the repository has a triage directory convention, use it and name the path in the commit. No product code changes in this card.

Columns: `return_id`, `module_path`, `caller` (file:line, or the plain word `none`), `caller_grep` (the exact command you ran), `daily_path` (the D3, D6 and D9 verdict: `on-path`, `off-path` or `not-applicable`), `disposition` (`caller-row`, `park` or `drop`), `reason` (a decision number, or the sha that supersedes the return).

The 17 come from the same list the number came from: REACH rows with an integrated sha on the delivery branch, minus the two wired per block dia-20261207-2335 (in2-26, in2-27). The desk's own count and the ids are in `returns/1ns-200/TRIAGE-1ns-200.md`: in2-18, in2-19, in2-20, in2-36, in2-37, in2-39, in2-4, in2-6, in2-21, in2-22, in2-23, in2-25, in2-28, in2-30, in2-31, in2-34, in2-38. Re-derive from your own source rather than copying this list; if the list is not 17, write the new number and which ids changed, and say why.

Call site: none in product code; this is a read. The deliverable is the table. The architect cuts the caller rows it proposes into the BACKLOG tsv and lands them in separate cards. While a callerless return has no row, no lab writes a caller for it (B8).

Done: there is no test target. The check is pasted verification, all of it in the return:
- the row count, and the count of each disposition;
- every row carries a file:line or the plain word `none`;
- every `caller_grep` line is pasted, and it returns exactly 1 match for a file:line claim and 0 for `none`;
- every `park` row shows a decision number (D3, D6, D9 or a named block id);
- every `drop` row shows the sha that supersedes it, checked with `git cat-file -t`.

Secret scan, pasted: the table carries only file:line references, no source bodies and no credentials; a scan for key, secret, token, password and private-key markers returns 0 lines; the attribution guard grep, the five-word pattern from the provenance line unchanged, `grep -c "Full run requested by architect"`, returns 0.

Rules: touch only the new tsv and, if you create one, its directory. No product code, no patch to any Swift file, no branch, no push, no network. If a claim needs a private tree you cannot read, write NOT_RUN with its prerequisite in that row instead of asserting a caller. Secret scan clean; no private tree path in the return.

Destination: goreda integrates onto the delivery branch; the table is documentation and lands with the round.

Return: returns/1ns-217/ with the whole tsv, the pasted verification, and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.
