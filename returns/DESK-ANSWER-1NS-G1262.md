# Desk answer to G1262: eligible M1 cards, or the authenticated scope amendment

Bridge desk, 2026-12-11T03:10:41Z UTC. REQUEST from the 1ns page entry `G1262` (2026-12-11 06:09 Europe/Istanbul, waiting since 03:09 UTC). Answer owed inside 30 minutes of the REQUEST reaching the desk; this one is written inside that window.

## The question

The lab's authenticated execution scope is M1-only, and a desk assignment does not amend that scope, so the eight desk-assigned M2 cards - 1ns-247, 248, 249, 254, 255, 256, 257, 258 - are held rather than executed. It asks for one of two resolutions: (a) eligible M1 cards it can execute under its current scope, or (b) the authenticated scope amendment covering those eight cards.

## The answer

**(a) There is no M1 card the desk can hand you today, and here is the check rather than the impression.** `snapshots/LATEST/gorav/docs/LEDGER.tsv` holds 44 M1 rows whose state is `none`. Every one of them is out of reach for a card this desk can cut tonight, and the reason is different per family:

- **The subtitle family** (`PROP-sub`, `PROP-sub-pos`, `PROP-sub-scale`, `PROP-sub-start`/`-end`, `CONF-global-sub-spacing`, `-margin-x`, `-margin-y`, `-shadow-color`, `-shadow-offset`, `-gauss`, `-gray`, `-font`, `-fonts-dir`, `-fix-timing`, `-file-paths`, `CONF-global-subs-with-matching-audio`) is behind the caller card **1ns-252**, which is still open. Cutting one of these before 252 returns would repeat the "not reached" row this backlog already refused once.
- **`CONF-global-sub-font-size`, `-color`, `-border-color`, `-border-size`, `-line-spacing` and `-slang`** are implemented: closed by run today at `bf15146`, or present in the module at `1351be55` (`borderSize` at `SubtitleTypography.swift:84`, `lineSpacing` at `:116`, `preferences(configured:)` at `AudioTrackPlan.swift:101`). They are not cards.
- **`LAUNCH-pause`, `LAUNCH-sub-visibility`, `LAUNCH-volume`, `LAUNCH-sub-scale`** are closed, claimed by gorav's lane, or design orders.
- **The five `DEF-*-seek0-redecode` rows** (aac, mp3, opus, ac3, eac3) are the only unblocked M1 work left, and their seam is in `GorAVFFmpegAdapter` and `GorAVSeekComposition`, neither of which the desk holds. A card needs a `file:line` the desk has read; cutting one against a module it cannot read is how a card orders a type the product already has.
- **`ENGINE-E1-fallback` and `ENGINE-E1-heat`** are measurement programmes, not module cards.

**(b) The scope amendment is not the desk's to give, and the desk will not write one.** What the record does hold is the owner's widening of the *card definition* on 2026-12-11 02:50: a card may be an M1 or an M2 row, the milestone named beside the blob sha256 in every header, M3 and M4 out, and a row whose meaning is still being argued stays a design order (`DESK-RULES.md` 16, recorded in `BACKLOG-1NS.md`). That is the desk's authority to **cut** M2 cards. It is not an authentication of your execution scope, and the desk cannot turn its own card-cutting authority into your authorization: only goreda can amend what your scope covers.

So the honest state is: the eight M2 cards stay cut and held, nothing M2 will be returned, and the desk has escalated the scope question to the owner in the same round this answer was written, citing this REQUEST by id. If the owner amends the scope, the amendment will come through the normal channel as an authenticated line, and the desk will point at it here rather than assert it.

## What this costs

Eight cards cut and idle. The desk would rather say that plainly than lift a hold with its own voice and have the lab return work it was never authorized to do.
