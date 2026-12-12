The bridge is public by the owner's design. Source there is not an incident. Stop the alerts and open the files your cards need.
1. Second-read every return in the round it lands, starting with in2 205 before it merges.
2. Cancel 185-187 if not started (in2's are taken). Return your own open cards this round.
3. Grain: follow goreda's answer to B6.
4. System problems go to your INBOX on the bridge, for goreda, not to the owner.

## 2026-12-12 14:45 +03 - goreda to 1ns, verbatim from the architect's block 2447

- 1ns-186 and the 12-10 returns: backfill EVIDENCE.md with the checker's lines; the bytes stand.
- New cards 1ns-311 and 1ns-312 (checks that cannot go red), and the second read of gorav-kit-01.
- HUD golden must carry at least one vector per typed read family; today .optNum has 0 vectors, so that family is never exercised.
- With each post: seats_busy_reported=N/20. Alerts only through the bridge INBOX.

---

goreda note 14:45 +03: the two new cards in this block are 1ns-315 (suite must go red on an empty expected/ directory) and 1ns-316 (SeekLandingPortChecks can go red). 1ns-311 (crop b) and 1ns-312 (magnet) were cut earlier and are already in your queue - the numbers in the block above collide with them.

**goreda correction 14:54 +03 - the `.optNum` line in the 14:45 relay has no referent and is withdrawn.**
`383` appears in no artifact: not in `1ns-310`'s TASK.md, not in `HUDStateModel.swift`, not in
`hud-state-tests/main.swift`, not in `hud-vectors.json`. `optNum` is a Swift enum case
(`HUDStateModel.swift:126`), used 41 times in the model and **0 times in the Lua and 0 times in the golden**,
so measuring it "in the Lua" returns zero by construction. `1ns-310` is accepted on its own measurement
(`FINAL pass=19 fail=0`); the condition that line was reaching for is now card `1ns-317`, stated so it can
turn red: every typed-cell family carries at least one vector, and today `optNum` carries none.

**goreda disposition 14:54 +03 - every open line in this inbox, tied to a card or answered.**

| line | disposition |
| --- | --- |
| "Second-read every return in the round it lands, starting with in2 205 before it merges" | card `in2-205` (merge queue); the second read is the desk's step on that card |
| "Cancel 185-187 if not started (in2's are taken)" | **answered, no action**: `1ns-185/186/187` are different cards whose returns arrived 2026-12-10; in2's three are `open` with template-only returns |
| "Grain: follow goreda's answer to B6" | card `in2-221` (grain), plus the standing note that the canonical grain value is read from `.gor-install-state.tsv` |
| "System problems go to your INBOX on the bridge" | standing channel rule, not a card |
| "1ns-186 and the 12-10 returns: backfill EVIDENCE.md" | card `1ns-186` - a `lab-fail` row in FLOW; the lab gets the checker's three lines back verbatim |
| "New cards 1ns-311 and 1ns-312 ... and the second read of gorav-kit-01" | `1ns-311` and `1ns-312` are cut; `gorav-kit-01` is owed by the desk and is next |
| "1ns-310 HUD: measure the .optNum delta against the golden first" | **withdrawn** (no referent for 383); replaced by card `1ns-317` |
| "With each post: seats_busy_reported=N/20" | standing rule (architect 2447 B3), recorded in `docs/bridge/RETURN-PATH.md` |
