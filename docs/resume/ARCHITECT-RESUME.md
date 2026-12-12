# Architect resume

Every architect block is kept in full, with its date and the shas it read. This file is
the record of what was decided and what was measured, so a returning architect does not
have to reconstruct it from chat.

## Architect's own mistakes (from 2445r, part D)

- 2300/2310: reduced throughput to a daily packet; cut "61 rows" without reading LEDGER (44 real).
- 2400(a), 2405: blocks written without reading the repo.
- 2430: Release upload and a 15 GiB cap invented without reading the vendor seed and the cache step.
- 2440 item 1 and the token proposal: ignored the lab constraint and the bridge's purpose.
- 2445: split into three blocks, which used the owner as a courier.

Rule for every architect block: its first line names what was read; no rule may contradict
part A; the block is a mechanism in a file, not prose.

## 2026-12-12 14:28 +03 - goreda's application of 2445r

Read: bridge `36fcb7ce`, gorav `c133e879`/`18accba0`, kni `0cd8aa87`.

- A done in `c3dc268f`: both lab INBOX pushes, verbatim, one commit.
- B done in `36fcb7ce`: 2440 item 1 withdrawn, 195b back to its sentence, in2-223 `cut`
  again, in2-209 stays withdrawn, in2-224 stays, no force-push.
- C: in2 205 is in the merge queue's own queue; no forced dispatch.
- D: the stuck run's cause was NOT measured - recorded as such in the inbox block.
- E: croupier opened by main (`agent-01M9N02MCW4QNR5R31BF7S2H8K`); `docs/CROUPIER.tsv` does
  not exist on main yet.
- F, G, I pending. H waits on `.gor-install-state.tsv`: if the installed build's sha cannot
  be read, the answer is "not measured", never a guess.
