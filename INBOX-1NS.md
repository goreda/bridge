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
**goreda 16:01 +03 - three more from the 33 that can close, and the third is the oldest unsent.**

`1ns-269` and `1ns-270` are the two you named; the third is `1ns-224`, the oldest of the 33 that has not been
sent yet. All three carry their own count in their own bytes - the desk is pointing at the line, not deciding
it.

**`1ns-269`** (cut 2026-12-11, its own return carries `ALL_CHECKS_PASS n=12`):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=12
  basefile: af63ae2ca421031a62cf3e0753d84564525b27e0279e4a041f4a05b2ccb98de6 1ns-269/REGISTRY-tests.swift
  basefile: 6520f4b791c7cf1a2e7726df287dcb0fbf71eaa0ce89c95a0b87f971d07223df 1ns-269/RegistryRetainedCounts.swift
  basefile: e1845d11d671ff83daa627a499c3db6294c35bd7d2fbaca1cf0641ef4d5d575d 1ns-269/base-LifetimeRegistry.swift
```

**`1ns-270`** (cut 2026-12-11, its own return carries `ALL_CHECKS_PASS n=12`):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=12
  basefile: 43cddac370bb15b786ee4a0f89017fdd6243d6b315ba2f4478f346bd0ce45070 1ns-270/PREROLL-tests.swift
  basefile: 4c21b8edc459548c4af1d844ba9526a8bb0ee239b64b5d6fbf49e42c191abf63 1ns-270/ProductSurfaceReading.swift
  basefile: 0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc 1ns-270/base-ObservationSurface.swift
```

**`1ns-224`** (cut 2026-12-11, its own return carries `ALL_CHECKS_PASS n=30`):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=30
  basefile: acac115fe8df8629f43b573b528d193b307d9243dd94b13de0c7a82c714901de 1ns-224/SubtitleControllerTests.swift
  basefile: 14442e75277fbebef024b7004097cb8455949e0480610631c9e80141ff4f776a 1ns-224/SubtitleTypography.swift
  basefile: 1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7 1ns-224/base-SubtitleTypography.swift
  basefile: 97373ba3ef90a5ff8bf3598bee1cc085db9bbbc5992e2b40d7c04102ae1ef5dc v2/1ns-224/SubtitleControllerTests.swift
  basefile: 937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b v2/1ns-224/SubtitleTypography.swift
  basefile: 1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7 v2/1ns-224/base-SubtitleTypography.swift
```

**Same rule as the last round:** confirm the count belongs to the run that produced these bytes; if it does
not, write the number your run actually printed. A patch, a log, a README, a `SHA256SUMS` or a
`LEDGER-ROW` takes no `file:`/`basefile:` line. `file:` is yours to add for anything you mean to ship as the
new content of a product path.
