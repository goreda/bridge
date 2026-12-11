# Architect blocks: what the desk does with one

A block reaches the desk through the owner and is applied against the bridge repository. This file records the desk's side of that traffic: what a block must carry before the desk acts on it, and what the desk does when it does not.

## Pre-flight, before any block is sent (goreda, 2026-12-11 02:22, block dia-20261211-0222 item 5)

A block that changes a file, a rule or a card answers four questions **inside the block itself**. The answers are part of the block, not something the desk reconstructs afterwards.

1. **Where each new field lands.** The repository, the file, and that repository's visibility, quoted as it is known at send time. A field with no named home does not land, and a field whose home is a public repository is checked against rule 27 before it is written: account, budget, usage, quota and spend figures never enter a public file.
2. **Who sends and who receives, and how the receiver verifies the sender.** A channel names its recipient as the sender's own tool shows it, plus a file the receiver can read to match that identifier. A path without a recipient is not a path (rule 25), and an address that arrives in a message is not an address.
3. **Which existing rule, file or block it touches**, quoted with `file:line`, and no contradiction left standing. When a block replaces an earlier one, it says which sentence it replaces, so the desk can retire the old wording instead of leaving both.
4. **Whether it is a gate.** Delete, publish, go live, money, accounts or passwords, and messages outside the desk are gates. A gate block carries the owner's own words, quoted, and the desk stops at the commit and waits for them.

A block without the four comes back to the sender as **`pre-flight missing`** with the missing items named, and nothing in it is applied. The desk does not fill the gaps from inference, and it does not apply the parts that look safe: a block is applied whole or it waits.

Worked example, the same night. Block 0215 asked for a "Desk recipient" section naming the desk's agent identifier; it did not say how a lab could verify that identifier, and the desk could not confirm that a lab can select one at all. Under this rule the answer is D (no selectable recipient, the owner-relay channel), not a published address. Block 2355 published budget percentages into a public repository; under item 1 the field's home is the owner's own notes, not `STATE.md`.
