English translation of the lab's original; original 8009 B, sha256 49e1f99f99de93a3202b8b25a2e400beb3c27e68973478b4b64dea96ab27bd79, held outside the repo.

1ns SYSTEM DESIGN | PHASE 2

Basis: review/PHASE-2.md, review/EVIDENCE-REPORT.md and the correction 03:15 at its end. I read no other design. The switches and deletions below are a proposal; none of them has been applied.

D1. The problem
The rate of producing records has passed the rate of changes verified on the owner's Mac. In R2, S4 has 6 owner-evidence lines in 4.5 days and S3 has 61 lines in 9 days. In the 03:15 correction it is recorded 12 times that the application's behaviour did not change in the delivery branch's log. N1 and H2 show two separate gaps: there is no receipt for the installed tree, and lab work that enters gorav main is not counted as having reached the owner's build. In F5, 9 returns were lost in transit for 12 hours 45 minutes. The design's goal is not more records but closing these three gaps: delivery, build and test must be proven separately; the owner must not carry files in between.

D2. Roles
The owner tries the product on his own Mac and makes the acceptance decision. The architect writes the problem, the boundaries and the acceptance criterion; he reviews the evidence but carries no files. Verifying most of H1-H10 is the reason to keep this role; H4/H9 are the reason the architect is not a mandatory stop on the delivery line. The writer owns integration and the move to the delivery branch; he does not write the state and count lines by hand. The desk keeps two real jobs: verifying the return and routing the decision. The first goes to a script, the second to the writer. The labs return code, fixture and tests as whole files with a manifest, may review each other's work but do not accept their own returns. 1ns's own claim collision, its hard-to-reach download path and its manifest error fall under the same rule: verification not by word but by byte and receipt.

D3. From card to the owner's Mac
1. The card is cut from a pinned snapshot. The card holds the source tree and the base file hashes.
2. The lab returns the whole file, the tests, the manifest and the result it measured. Steps that were not run stay explicitly NOT_RUN.
3. The script on the writer side pulls the return. It verifies the archive's outer hash, that the paths in the manifest really exist, and each file's inner hash separately. It mirrors a successful return and writes a receipt. Mirroring is not acceptance.
4. The writer merges the change that passes the required checks. The ledger line is produced from the merge commit. Linux green does not stand in for native green.
5. The delivery branch takes the verified gorav revision. The delivery commit carries the source revision and the manifest; the delay is visible separately.
6. The owner runs the single build command on his Mac and does the required product test.
7. The build script writes the receipt of the installed tree. The owner's test decision is recorded separately. A successful install is not owner-tested by itself.
So only the sixth of the seven steps passes through the owner's hands.

D4. 60 workers without tying them to a single queue manager
For a file or an explicitly defined file chain there is one writer at a time. Independent files run in different lanes. A claim is atomic and timed on the card identity and the base hash. If the lease ends the work goes back; a late return is not merged with the old claim. The next card in the chain carries the expected output hash of the one before. If a runner stops, only its own card waits; another authorised writer can run the same check. A worker waiting on the same file moves to an independent card. 60 is a design target, not proven capacity. I test it not by the number of workers but by claim collisions, queue wait time and the rate of changes the owner tests.

D5. F1-F11: code or text?
F1: CODE. Do not leave the first compile to the owner's Mac. No merge without a writer check in a suitable environment; if there is no native evidence, label it NOT_RUN.
F2: CODE. Overlay protection, retire authority and its limit, and byte-level rollback are kept. The retire list comes from the manifest difference; no hand list is used.
F3: CODE. The gate reads the installed tree and the delivery manifest, not a model tree. What the check tests must be the failure itself; an unrelated green gate is not evidence.
F4: CODE. One authoritative record branch; a write check refuses to create a record in a second branch.
F5: CODE + TEXT. The receipted script mirror does the carrying. The remaining text says who receives the return and who is gone to on a definite error.
F6: CODE. Counts are derived from the record. Missing paths and hash differences are counted separately; no manual totals.
F7: CODE. Before release check the target's visibility and that the data suits that target. If the scope is unclear, do not publish. Do not leave sensitive numbers and information on a linked page.
F8: CODE. Keep the post-launch watch and the rollback to a verified previous version. Build green is not evidence of a running application.
F9: CODE. If source and line information is missing, show that plainly in the build output; do not lose the source needed for the fix.
F10: CODE + TEXT. A repeated user defect enters work as a red regression test that catches the same failure. The answer says which test went from red to green; it does not stand in for the test.
F11: CODE + TEXT. Measure the age of the return and raise an alarm when the service window is exceeded. Deciding which work free capacity goes to is a planning decision; the alarm must not depend on a human remembering it.

D6. The measure
The primary measure is the number of changes the owner tests per day (C1). The same change reported again in the same install is not counted a second time. A change does not enter this count unless the source revision, the install receipt and the test decision exist together. Secondary measures: the age of the last receipted install and the returns that have exceeded the service window and are undecided. Return, mirror, ops green, merge and acceptance are separate fields. So a rise in one does not look like progress in another.

D7. What do I remove?
After the replacing path is proven: manual totals and board corrections; the second ARCHITECT-INBOX copy; state values that no transition writes; text rules rewritten in place of a working code gate; the owner carrying returns by hand; empty rounds opened only because the clock filled. Historical records stay. No deletion is counted as approved by this design.

D8. The gates that need the owner's decision
First, the branch protection in H5: the decision to close a merge that does not pass the relevant check. Second, the single command on the Mac and the acceptance criterion: the script measures and records, the owner gives the acceptance. Third, the decision to retire the old transfer and the second record after the parallel trial. Lab access to the private repo, a new account or a paid CI are not preconditions. The pinned snapshot and the existing authorised writer path are enough to start; I assume no new access for anyone.

D9. Switching without stopping delivery
First add the build receipt and keep the current path. Then run the automatic mirror in parallel with the hand-run path for a week; every day the return identity, archive and file hashes, decision and delay must match. If a receipt is missing or different, do not remove the old one; record the difference as an error. If the match continues, make the script the primary path for new returns; keep the rollback open. Verify the move to a single record branch the same way first, then close the old writing path. Meanwhile the labs' whole-file returns and the current card order do not change.

D10. The strongest objection
The objection: you rely on an automatic mirror that is not proven to work and remove the path that carries the returns today. The lab also has no write access to the private repository.
The answer: the lab does not need to write. The authorised writer pulls from the lab's current return path. Returns verified and mirrored at the bridge show that this path can work; they do not show that the automatic mirror runs continuously. That is why deletion is not the first step but the result of the parallel trial. If the new path does not produce the same receipts for the same returns on time, the old path stays and the error is recorded with the file and the step name. The success measure is not rounds or card count: more changes tested on the owner's Mac and fewer files through the owner's hands.
