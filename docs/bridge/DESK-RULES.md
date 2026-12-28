# Desk doctrine

Measured once, on `docs/bridge/DESK-RULES.md` at 8f537f20b, the tip this branch is cut from. That file is 294,427 characters and numbers to 210. Five numbers are absent (54, 60, 98, 183, 194), so it carries 205 top-level sections plus the two sub-rules 46a and 46b: 207 sections in all. 203 numbered sections are cited by a rule below, the two sub-rules are cited by rule 4, and two numbered sections are archive-only, 12 and 35, for the reason given at the end. 203 plus 2 plus 2 is 207, and no other count of sections appears in this file.

The 207 sections are not deleted. Every one moved verbatim, under its own number, into the archive - and the archive is held privately, at
`docs/bridge/RULES-ARCHIVE.md` in `goreda/instinct`, not on this bridge. It moved there on 2026-12-23 because almost every reason in it points at
a tree a public reader cannot open, and by rule 19 a coordinate that a reader can only look up in a private tree does not belong in a public file.
Nothing was edited or removed on the way: the bytes are the ones this file had at bridge a21c5d9d1, 294,427 characters. The numbers below resolve
there for us; a lab reading this doctrine does not need them, because the labs cite the doctrine. Each rule below names the archived numbers that carry its reason, so a citation still resolves and an incident is still one lookup away. The count came down because this file is what a person reads, not because a reason was thrown away.

Namespaces, so a reader can tell them apart by looking: a section is a bare number, as in rule 12, and a round is written `round 183`. A number that appears without the word is a section.

Why five numbers are absent, as far as the record goes: 54 and 60 are absent with their content moved elsewhere, 98, 183 and 194 are absent with no reason recorded, and 66 is present, which the older numbering note wrongly called absent. `RULES-ARCHIVE.md` is the old file verbatim, including its own preamble, so that note is still wrong there; this header is the corrected record.

`docs/bridge/DESK-RULES-REVISIONS.md` holds the revision log that used to sit in the old preamble. History is not rules, and it does not belong in the file a person reads.

A rule whose reason is lost gets re-added after the next deletion. Every rule below carries the incident that earned it, in its own text, in one clause.

The `Archive:` line under each rule cites numbers in an archive held privately, at `docs/bridge/RULES-ARCHIVE.md` in `goreda/instinct`. Those numbers resolve for us and not for a reader of this file, so each rule's own text is written to stand without them: a citation is where the reason lives, not where the rule's meaning lives.

## 1. The round happens on the clock, and the log is the evidence it happened

A round runs every 15 minutes, day and night, whether or not anything arrived, and its line carries the host clock at commit time rather than an assumed one. Rounds do not wait for returns; a round that finds nothing still writes one line. Forty-five minutes without a round line is a fault, because goreda reads the log and silence reads as a stopped desk. A round names the commit it read, after the fetch, and states the audited file's sha256, the base and the deletion count in its first lines. rounds 183 to 188 were stamped ahead of real time, which is why the stamp is the host clock and not a guess. Each lab files a daily line with its open cards, returns and lines that reached the product, and the desk never says a run passed: the count comes from the log or from a desk re-run.

The log records what happened and to which card, never where the product is. A disposition names the card and the outcome; a product pin, a product blob identity or a product path in a line is substituted like any other locator - [product pin], [product blob], [product path] - and the unedited value is kept in the private record. This clause exists because the log is the one public file the desk writes every hour: on 2026-12-26 round 356 reported a pin as unrecoverable and printed a nine-character prefix of it in the same line, and twenty-three product commit ids across the log were older than the round that noticed.

Archive: 1, 6, 7, 8, 11, 14, 20, 45, 119, 148.

## 2. The desk produces patches; it does not land, and it does not say a run passed

Landing belongs to the integrator. The desk's own sentence about landing carries evidence read from origin: the tip from `git ls-remote` for the ref and the file's blob sha256 and line count read from that same ref. A count comes from a log file or from a desk re-run, and the record says which. A lab question states its default, and the lab proceeds on that default and marks its return accordingly. Four desk patches sat on origin's base for ninety minutes while main asked why the desk had stopped, which is the shape of a desk that has confused producing with landing.

Archive: 4, 95, 104, 148, 159.

## 3. A card is a delta against main's file, and its base is measured at the cut

A card is one gate row end to end rather than one function, and cards are cut from a main-bytes snapshot rather than from the per-card archive. A card is not a whole file. Its base is main's copy of the file at the moment of the cut, read from `git ls-remote origin refs/heads/main` at that moment, and the card states `base=<blob> lines=<n>`. A base taken from a message is stale before the patch is built, which happened twice in one night, and a pending list is measured against the target's tip rather than carried from memory. The proof that a delta is right is the applied file's sha256 equalling the value the card declared; numstat is not proof. A mismatch at application is refused, never re-based by the applier. A report names the base it used, not the base it was given: the two differ whenever the target moved, and a sentence that repeats the assignment reads as evidence of a measurement nobody made.

The base count is the laboratory's to measure, and every card asks for it. Until 2026-12-24 the desk held compile authority and
the base number was the desk's; when that authority was pulled, cards began saying "no measured base count travels with this
card" and asked for a base run as a courtesy. That sentence stopped being true on 2026-12-26: a laboratory ran a SwiftPM target
at the pin on Linux Swift 6.0.3 and returned a base count of 38 on the unpatched bytes and a candidate count of 43 after the
patch, both reproducing. The module it patched imports Foundation and nothing else, and the package declares its test target
with a single source file, which is the whole reason the run needed neither the rig nor a Mac. So a card asks for four things
and no longer excuses itself from any of them: the base run on unpatched bytes with its count, the candidate run with its count,
both exit codes, and the first build error when it does not build. A card that still says no measured base count travels with it
is asking a laboratory for less than the laboratory can give.

A card also asserts things about the pin, and every assertion carries the check that established it: the path, the
commit and the line the desk read. On 2026-12-26 a card asked for a refusal type that the pin already declared, with the
lock-guarded record and the per-call attempt already in the same file. in2 received the card, ran the unchanged base
first and returned n=12, and only then closed it as already present - the type is declared with seven cases. So the
premise was established by the laboratory's own base run and not by an intake read before dispatch, which is the
stronger order and the behaviour this rule now asks for: the count came from the lab running the unchanged base before
it touched anything. Its premise had been inherited from a cut three weeks earlier and re-cut with new coordinates for a
new pin without being re-read, so the coordinates were current and the claim about what the pin contained was not. A
premise that comes from an earlier cut is therefore re-read at the pin rather than carried forward, a card that says an
artifact is missing, a runner exists or a file sits at a line names the read that showed it, and a card whose premise is
false at the pin is withdrawn rather than sent.

Archive: 2, 15, 16, 33, 38, 61, 62, 63, 65, 68, 163.

## 4. A delta enters only if it typechecks, and a new type compiles the whole lane

A delta that does not typecheck does not enter: four cards reached the lane in one night without it. Cards compiled one at a time prove nothing together, because two cards that touch one file or define one type differently both compile alone and fail as a pair. A `Run` section that globbed one module and did not compile is how this was learned, and a card whose module sits in a subdirectory says so in its Run block.

Archive: 42, 46, 46a, 46b, 55, 64, 66.

## 5. A packet carries the card's text and the base bytes, never the product source

The lab has the packet and the public record, not the product tree, so the packet carries the card's text and the base the patch applies to. What it does not carry is the product's own source file: a cut shipped a product file at a real byte count, the file with the card's change already applied, which is a disclosure rather than a
packet. The illustration here is invented on purpose - `PresenterShim.swift`, 5,112 bytes, a name in none of our trees - because a rule that
forbids naming the product must not illustrate itself by naming it. Read an invented example as a format, never as a citation. A packet carries at least one landing target, or it is not a card, and a card is cut only when its packet can stand alone. A superseded marker does not live inside the packet directory, because the marker changes the manifest it sits in.

Archive: 40, 81, 109, 185, 187, 190, 193, 196, 200.

## 6. A packet carries repo-relative paths, and every file matches its manifest

A packet carries repo-relative paths only, because a machine path in a public packet is both a disclosure and a lie about where the file lives. Every file is compared with its own MANIFEST row before the card is queued: one packet declared two files at bytes it did not ship. A card is cut only when every file it names exists on the bridge tree.

Archive: 110, 145, 151, 152.

## 7. A card's name and its demand line ask for the same thing

The card's name, its demand line and its acceptance sentence are one claim, and the gate measures them at the cut. Read-only work is cut as `review-` or `report-` and dispatched on its own; an `implement-` card asks for the delivery and carries no review word. The acceptance sentence is one measurable line, the SPEC's last, repeated word for word in the return. A card pins one state, not two, and two cards may land on the same field, in which case the packet says which one wins. A card names the file it touches, and no lane may already hold it.

Archive: 76, 114, 154, 160, 161, 162, 164.

## 8. Cut, recorded, in-product and taken are four states, and a card closes only when it is in the product

A card is cut when its packet exists, recorded when its commit is on the bridge's origin/main, in-product when the fix is in the product tree, and taken when its return directory carries the artefact. `PACKAGED` and `LANDED` are two lines, never one. A new file alone is never landed, however green its run: six cards carried the retired `RUN-PROVEN` label with none of them in the product tree. A ledger row names the commit the bridge serves rather than the desk's local one, a line that names a served commit says when another card shares it, a missing returns row is a lag rather than a fact, and an id is free only when the returns tree is free too.

Archive: 31, 51, 52, 72, 74, 83, 84, 138, 139.

## 9. Placement is a queue row plus an i2i push, and the row says it was sent

A row may not say a card was never sent without a check of the peer record behind it. "Held - no lab dispatch" is a claim about an event that either happened or did not, and the ledger is the last place that knows: on 2026-12-23 two rows said a card had never left the desk while the peer record held its send, its HOLD and a later reply, and the only reason the card was not sent a second time is that someone checked. So the claim is written after the check, and the check is named in the row. The same holds in the other direction: a row may not say a card was cut and not sent until the peer record shows no send, and on 2026-12-23 the queue row for the 16:37 wireframe card said "NOT dispatched" while the peer record held the send at 17:19 and its acknowledgement fifty-five seconds later.

A card's send record lives in one place, and it is the lab's inbox: `INBOX-IN2TINCT.md` for in2, and the equivalent file for the other lab. The peer record corroborates a send; it never replaces the inbox, because a card can be posted in the inbox and never travel as a peer message. On 2026-12-25 the desk answered "has this card ever been sent" from the peer corpus alone - 43,965 messages, none of them naming the card - and reported four cards as first sends. The inbox held each of their first dispatches, two of their resends and one withdrawal; three of the four would have gone to a lab that had already received them, and one of those had been withdrawn in writing. So the check is two reads in a fixed order: the inbox for the dispatch lines and their dates, then the peer record for the acknowledgement. A row that says "first send" carries the date of that first dispatch, and a row that cannot produce the date says "send history unread", which is not the same sentence as "never sent".

A placed card without a queue line is not placed: twelve cards sat in the labs' inboxes with every ledger row correct and no queue line, and 249 stalls traced to that pattern. A queue line alone is also not placement, because the labs read their messages rather than the queue files: 47 cards had a queue line and a claim count of zero. The row says whether the card was sent and when. A hand-edited queue stops closing, and the queue file is generated from the ledger. One queue row per card identity, a re-cut names the packet path it replaced, and a cut is not complete until its card is a row in the lab's queue. A card is cut when croupier's placement row exists, not when the patch is made. Whether a card was pushed is not measured by its name in an outbound message, and queue rows travel as data rather than as a patch.

Archive: 82, 97, 116, 117, 120, 124, 125, 144, 189, 192, 201, 202.

A populated `dispatched` field is not evidence that a card is running. Running means dispatched, with no return and no close recorded against it: on 2026-12-24 nine cards were counted as running or queued at two labs and all nine had either returned or never been sent - 0512, 0607, 1020, 0547, 1412, 0853, 1109, 0113 and 0759 - because the rows that said dispatched were never moved when the returns arrived. A count that can be produced without reading the returns will lie, and it will lie in the direction that looks like coverage. The count reads the returns. No gate may decide anything from free prose in a row: if a fact matters to a gate it gets a field, and the field is read from its own record. Four of today's defects were the same shape - a populated dispatched field taken as running, a clearance sentence that could not tell not-asked from refused, a row whose authority was 'carried forward by an order', and a basis that a gate recognised by the words 2026-12-22 appearing in a row. Each one went green because a sentence was there and red when the sentence changed, and the sentence was never the fact. The ledger's states are closed for the same reason: a card that has returned and not landed is `returned-unlanded <reason>`, and a card waiting on something outside the desk's hands is `blocked <reason> <date>`, with reasons from a fixed set. A blocked row is printed by name on every run so it is never invisible, and a block older than seven days turns red, because a block that lasts a week has stopped being a block and become an omission.   The clearance cell is read from CLEARANCE.tsv by tools/sync-clearance-column.py and is never typed: `cleared`, `refused`, `not-asked`, taken from the note's own first word. A note that only carries a previous order forward is not a verdict and reads not-asked, because an authority borrowed from a sentence is not a signature. Incident: a card sat an hour and forty-seven minutes looking like it was waiting for a clearance that had already been refused, because every row wrote the same sentence whatever the table said.A return is copied to custody, digested and recorded on receipt, and only then acknowledged: an acknowledgement that comes before the copy is a promise the record cannot keep. On 2026-12-24 a return was acknowledged at 07:59 and could not be produced at 13:29; it was found in a downloads directory by size and digest, and no name search could have found it because the files arrived as batch members with numeric prefixes. The same day made the same point twice: a name is transport metadata and a digest is identity.A red for a condition outside our control does not belong in the ledger at all: it blocks every other push and hides the difference between our defect and the owner's decision.

A card's text is not a packet without its payload. How a card's source reaches a lab at all is rule 38.

## 11. A check that does not stand in front of the thing it guards is not a check

`queue-shape-check.py` was written at 13:19 and the 13:25 cut wrote the row with four cells instead of five and trailing whitespace on it: the check was right and simply not in the routine, so the first reader to see the red was somebody else. A gate is a gate, not a rule to keep in mind: nine re-cut rounds were spent on cards whose checks were advisory. A finding is cleared by changing the thing it found, never by narrowing the instrument that found it. A file name a card introduces is checked before the cut, four flights that came back without a verdict were a form the desk could have printed, and the `waiting on:` line is written from the last relay read rather than from memory.

Archive: 47, 48, 71, 75, 177, 191, 205.

This section carries what was rule 30: Why this is a rule of its own: it is about instruments, not cards or rows, and it is the only rule that says a partial view must be reported as partial rather than as a fact about the whole.

Every instrument says which part of the world it actually read, and a view that is partial, stale, shallow or unreachable is reported as exactly that rather than as a fact about the whole. A gate that could not read its input is not a passing gate; a gate that read a stale copy is not reporting on the tree; a box with no route to a repo is reporting on its own reach. The shape appeared five times on 2026-12-23, in five unrelated instruments: a compile gate reporting a red compile because it read the wrong file, a ledger exiting green after failing to read its input, a concurrency group keyed per run so it bounded nothing, a queue read from the first page and reported as complete, and a checkout's missing file reported as a missing gate. One failure, five costumes: a local or partial view presented as a fact about the whole. So the three answers are fixed - read, could not read (named, and not this run's verdict), and read and it failed - and no instrument may collapse the middle one into either neighbour. Incident: the same afternoon, a scope that could not be computed was reported as 332 violations until the gate learned to say LANDING_TARGET_SCOPE_REDATED and blame no row.
## 12. A number travels with what counted it

Every count names what it counts, and a total is summed from the per-file numbers printed beside it: round 193 printed per-file numbers that added to 39 and 7 above a total of 38 and 6, and the per-file lines were right. A count is never taken from a truncated output; a head, a tail or a LIMIT is a window that still prints a number of lines. A number is written with the commit it was counted at and the command that counted it: "68 rows" and "108 rows" for the same table were both true at different moments, and "service 215 pass" measured 216, 384 and 97 on the same tree depending on the target set. A card takes numbers from a recorded line, never the line itself, because two cards were placed carrying the owner's real plan line: a media file name, a capture path and a session id, on a public bridge. Deletions are stated by file with their count rather than as a total with a location. A `FAIL` counter is split by log section before it is counted, a line range is counted the way an editor counts it, aliveness is measured at the file the thing writes to, and the `n=` in a placement line is the number that card's own run printed. The box is part of what counted it, and the environment inside the box is part of the box: the same command at the same commit gave 508 tests / 491 pass / 17 fail on the desk's box and 413 / 395 / 18 on the architect's for the same two trees, because one box carries a runner the other does not. So a count from another box is a report and never a comparison, and a comparison is written as one box, one command, two trees, both counts, and the failing set listed line for line. The reds are the case that shows why: 17 against 18 cannot tell a new red from one that never ran here, so a suite whose totals move by box is a check whose signal distinguishes nothing, and two seats spent a round trip comparing two memories of a suite before either saw that their deltas had always agreed.

A measurement quoted on a card travels with who ran it, on which bytes and when, and a card may say "in the packet" only when
the artifact is in the packet. On 2026-12-26 a card told a laboratory that a controlled runner in its own packet had printed two
PASS values, and the packet held no such runner while the replay that did ship could not run at that pin because its data files
did not exist there. The numbers were right and the provenance was wrong, which is the more expensive of the two errors: a lab
that is told the check already exists goes looking for an artifact instead of running the check, and comes back with a NOT_RUN
that reads like a packet defect. So a quoted number names its runner and its bytes, and "in the packet" is a claim about the
packet that is checked before it is written.

Archive: 10, 19, 26, 43, 67, 79, 80, 100, 107, 130, 149, 150.

## 13. A file or a pin is named by four fields, and the hash says which kind it is

A file is named by `(ref, sha256, git blob, lines)`, each labelled. Two people measured the same two files at the same ref and reported different hashes with identical line counts; nothing had diverged, they were different hash functions of the same bytes. A blob sha is read from the repo, never hashed from a download. A digest is measured before it is written and a pin is copied whole: a landed card carried a 41-character pin, a 40-character sha with a stray character typed by hand, and nothing failed because nothing checked it. A pin is computed on the file the reader will read and says which file that is; the 0833 packet pinned slices, and a digest of a slice proves the slice. A witness pin names the bytes it is evidence for. A sha in a queue row, a report or a message carries one of three states, and the record says which.

A card's public half names a product file by path and line and never by a blob identity. An address in a public instruction is a
map of the private tree, and the instruction does not need it: a path inside the packet and a line are what lets a laboratory
find the file and read the line, and an identity adds nothing to that. Verification against an identity belongs in the private
assignment the laboratory holds, so a card that wants to say "check that this is the bytes I mean" says it by path and line and
lets the assignment carry the identity. The rule runs forward: cards already out are not re-cut for it, because a card's text is
the record of what a laboratory was asked to do, and rewriting many of them is not the same act as cleaning an exemption
rationale in a table.

Archive: 11, 36, 58, 69, 73, 78, 92, 113, 166, 168.

## 14. A snapshot is not the record, and a copy is not the file

The desk holds snapshots of the product trees, not the trees themselves. A stale copy nearly produced a card: the file existed on the bridge in two versions. The name is left out and the illustration is invented
(`CacheLanePolicy.swift`, in none of our trees) for the same reason rule 5 gives: a real product name in a rule is a coordinate of a real
event, and this rule is about the shape of the mistake, not about which file it happened to. A committed audit JSON carried a `/tmp/` path in an import error, which is a producer defect, not a record. Read the target tip's copy of a shared file before cutting a patch against it, and read the served page rather than a cached render.

Archive: 28, 30, 36, 41, 57, 87, 89.

## 15. The bridge carries product material and never personal data

The bridge is public; that is a property, not an accident. What may travel is product material and digests, which are facts about bytes rather than the bytes. What may not is a home path, a media file name, a session id, a user name or any of the owner's own data. Two cards reached the public bridge with the owner's real plan line inside them and were withdrawn the same evening. A privacy allowance names one exact path and is pinned both ways; the gate's skip list is a finding, not a convenience. Which repositories travel is a grant with a scope: gorav material goes over the bridge, gor, middots and kni source does not, and a repository's visibility is checked before a field enters it. Nothing in this rule is permission to place product content on the bridge. The question about product source is now answered by the owner's own standing rule that nothing private is made public: the bridge is never a source carrier - not a product source file, not product source inside a note, not product source in a row - and what travels is the requirement and the observable behaviour. A lab that needs source gets it by a route that is not this repository, and a route that turns out to be too narrow is a route question, not a reason to place source here. The morning that decided it: three public-copy leaks in one day, all of them prose we wrote in good faith, which is the argument that source on this surface is a mistake waiting for a date rather than a policy.

A product file's name beside a git blob identity is neither source nor metadata; it is a product-source locator, and the table
has no class for it because its two classes cannot hold it. Source is the bytes, metadata is a fact about a file that does not
point at its content, and an address says which file and which byte sequence without carrying either. An abbreviated identity
cannot be resolved without the private repository; a full one is an exact object that anyone holding a copy can produce and
anyone at all can verify, so the two differ in strength and not in kind, and a full identity is refused in a rationale outright.
So a rationale says why a file is exempt and does not make the file findable: where a row has to show that a card or spec named
the file, it cites the line by file and line, path segments and blob identities are both substituted in the quoted form, the
unedited sentence stays in the private record, and the row adds no identifier of its own. The class header in
`tools/no-product-source-baseline.txt` therefore requires five things of every row it admits: the reason in the class's own
terms with no identifiers of its own; the cited line with its file and line whenever the row names a product file; the quoted
form with both substitutions applied and the original named where it can be read; a statement that every identifier in the row
comes from that citation; and the row's own path under the roots the class allows. On 2026-12-26 one row's rationale carried two
product file names with abbreviated blob sha1s inside a quotation of a public spec, which is the case that shows why the
substitution has to cover identities and not only paths, and why closing such a row by deleting the identifiers is cosmetic
while the spec that carries them is the decision that matters.

A commit id of this repository is not one of these locators. It is public by construction, it resolves on this tree, and it
addresses nothing in the private tree, which is why a log line naming the commits a round landed is a record rather than a
finding. The class covers addresses into the private tree; substituting this tree's own ids would make the record unable to
name what it recorded.

Archive: 27, 56, 101, 105, 115, 128, 134, 209.

## 16. No identifier enters the bridge, and a residue is decided rather than discovered

A message id is a handle and still does not belong on a public surface: the returns ledger gained push and reply columns and put peer message ids into the public bridge, and a correction later cited the owner's own message identifier as proof. A snapshot copy of a commit carries the ids of the commit it copies; that residue is counted and decided by a person, never refused silently and never left unread. The list of values a restricted return must not publish cannot live on the bridge, so the gate takes it from a private file.

Archive: 126, 127, 134, 198, 199, 203.

## 17. A refusal from the gate that guards a push ends the push

A push to bridge main ran on the line after the prepush script exited non-zero, and the gate that would have stopped it was never reached. A refusal is not a warning and no chain may reach the push without passing it. A required status check that did not run is not a pass, and the push is recorded as a near miss rather than a clean one. A gate that runs on an argument it did not understand has not run: an unknown flag read as a path either fails with the wrong message or scans a directory that is not there and reports clean, so an argument a gate does not understand is refused and never interpreted (main, 2026-12-23 13:09). A push to bridge main went through with the required privacy check not run, the platform's own line on that push said the check was expected, and a hand run of the gate on the tree that was already public returned fail=0. That is a report about a tree anyone could already read, not a pass: a later run of the same check does not clear the tree it was already public in, and whoever pushed establishes whether the protection applies to the ref they pushed, because if it does not, every push through that path has the same hole. And a check that runs on push cannot gate a direct push in this repository at all: it is structurally a report on bytes that already exist rather than a door in front of them, which is why the work arrives as a pull request. The gate reads the cut in hand rather than the cut directory, because marking a historical packet superseded once looked like a new cut. A column has one owner, and a push names the columns it changed. `placed.tsv` is croupier's file and a cut carries no hunk of it, the receipt-manifest gate audits image claims as rows with a landing commit, and when the ledger touches a card's own text the packet carries the note.

Archive: 90, 111, 133, 188, 197, 204, 206, 207, 210.

## 18. Re-read before you write, and a patch may not delete a line it does not own

A file written from a copy taken before the last fetch silently drops a line someone else wrote. A patch cut on an older base carries its diff against that base, and the lines it does not own go with it: one patch deleted three log lines it had not written. A correction replaces the sentence it corrects rather than appending a second version, and `git diff --check` runs before every cut.

A table is never rewritten through a parser. A round-trip - read every row, write every row - has changed every cell it did not mean to touch, and quoting is the first thing it loses: a cell quoted because it carries a quote or a newline comes back bare, so one cell spanning lines becomes several and every reader that takes a column by name is reading a different file. Edit the row in place, or restore the file's blob from before the edit and then edit the row in place, and prove it by diffing against that earlier version: the diff is the rows you meant and nothing else. Incident: 2026-12-25, closing one card rewrote `docs/DISPATCH.tsv` through a csv round-trip and unquoted thirty cells in a 30-line commit where a single row should have changed; the repair was to restore the blob the file had before that commit and edit the one row in place, and the proof was a two-line diff against the pre-damage file.

Archive: 34, 41, 44, 106, 176, 182.

This section carries what was rule 31: Why this is a rule of its own: it governs stamps and the repair of a record, and its subject - a number chosen because a gate compares it - is not covered by the instrument rule, which is about what an instrument may claim.

A stamp records when a thing happened, not when it would be convenient for it to have happened, so a gate may refuse a stamp
that is ahead of the clock and that refusal is the gate working. The repair is to wait for the clock or to re-stamp the thing
forward; it is never to edit the rows a gate reads so that the gate goes green. Editing rows to pass a gate is the same
failure as a run that reads its input wrong and reports zero: the record stops describing the work and starts describing the
check.

The shape cost twice in one afternoon. `place-row.py` refused one command and accepted the same command a minute later,
because the stamp on it was written ahead of the clock. Then a cut directory was named 16:51 while the clock read 16:44, and
the cut-is-queued gate refused it; the repair taken was to let the clock arrive rather than to re-point twelve rows that
pointed at those bytes, because a re-point would have made the ledger agree with a name that was wrong when it was written.

This does not make a stamp immutable. A stamp corrected because it recorded the wrong minute is a record corrected; the
correction says what the earlier stamp claimed and why it was wrong. What it may never be is a number chosen because a gate
compares it to something.
## 19. An absence claim states the scope it scanned and the absence it means

A search that returns nothing answers a narrower question than the one asked. `grep -E` alternation, a glob over one module and a `head` are all narrower than the tree they claim to have searched. "No caller" or "no reader" names the scope in the card's own words, and a new public case arrives with a caller scan that counts switches and default arms. Six cards added typed readers and passed their runs while the product used none of them. A "none", "no file" or "not reached" statement quotes the command and the output in the same message. A path is derived from its root rather than split out of a string, a threshold constant carries the space it was chosen in, two numbers are only comparable when their fill rules match, and a base red names the card's own symbols and nothing already red.

Archive: 23, 24, 32, 39, 49, 50, 59, 77, 88, 94, 146, 171.

## 20. A card's claim is only as wide as its evidence observes

A card cannot claim a result its fixture never observes, and when the acceptance measures something the scope sentence does not cover, the scope sentence is the definition. Assert behaviour; assert wording only where the card's own text supplies the wording. Every clause names the packet file and line that supports it. A verification card states its falsifier, a guard card says it is a guard rather than a defect, and a card that claims a rule or an exemption ships a fixture that would fail if the change had been made the wrong way. A comparison-claiming packet carries both sides of the comparison, a card names who is accountable rather than who is authorised, a decision that reports a condition never repairs it and a card that asks for a report gets a report, and a card cannot attribute feedback to a party that never saw the packet. An answer to the architect goes in two places, and a channel definition names its recipient.

Archive: 13, 25, 37, 99, 102, 123, 131, 135, 142, 143, 156, 165, 173, 174, 175, 180.

This section carries what was rule 27: Why this is a rule of its own: it is the only rule about what a public half may say, and no earlier rule governs the shape of an example or a description - folding it into the card-shape gates would put a judgment where a pattern match belongs.

An example that shows one side of a two-sided question is an answer key with the numbers filed off, and it teaches the answer without the reader noticing, which is worse than telling them. A public example therefore shows both sides side by side, symmetrically, so that neither the answer nor its negation can be recovered from the format; a description says what the card asks, never what the difference means. The incident that earned this rule is recorded in the private card record, not here, because an incident written into a public rule can leak what the rule forbids - a rule whose example names the side a card did not take is itself the answer key.
## 21. Destructive changes and synthetic cards never go to a lab

A card whose change can delete, expire or overwrite user data never goes to a lab. A synthetic card is never written. A change that nothing in the product reaches is preparation, not a product change, and it lands on the bridge without being dispatched. The labs exist for work that enters the product line: `cap-the-unsent-store` was cut, queued and pinned before anyone read what the store held. A queue carries a ranked backlog of cut-ready cards and a row outside the module set leaves the backlog rather than ageing in it, a card that needs the bridge is handed over as a file with its pin, a tool is pinned at its release point, and a card that adds a file carries its policy row.

Archive: 3, 18, 40, 53, 93, 105, 136, 155, 158, 172, 178.

## 22. A return is bytes or words, and the record says which

A row that comes back carrying bytes carries its target tree and its integrator at the moment it returns, because a row that arrives without them cannot be routed and an empty cell fails nothing. A row that carries words and no artefact says `words-only <reason>` and leaves the `returned` family, so no queue and no count reads it as work waiting for a slot. Measured on 2026-12-23: of 112 rows saying `returned-unlanded awaiting-tree`, 47 carried words, 64 carried a claim about a commit and one carried work an integrator could pick up. `returned` is a transit state, and a return is bound to a packet commit rather than to a card name. Every return ends with a `waiting on:` line, a return lands in i2i or the group channel rather than on the desk's page, and the four states of a return are named separately in the round line.

Archive: 5, 22, 91, 96, 121, 122, 169, 186, 208.

## 23. A public row records the state change; the private ledger records the evidence

A count of pins is not a count until it says how it matched: `[0-9a-f]{40}` finds its forty characters inside every
sixty-four-character digest that happens to contain them, so a search without a word boundary reports sixteen pins in a
file that holds none, and every sha256 in a ledger becomes a fabricated pin. The pattern carries its boundaries
(`\b[0-9a-f]{40}\b`) and the count names the pattern. Incident: 2026-12-25, two seats reported 4 and 9 unresolved pins
for the same commit; the difference was not the ledger but the match, and the wider number came from substrings.

A `DISPATCH.tsv` row may say what state a card is in. It does not carry the evidence, and it does not carry a column that answers nothing: `landed_at` was read as "still running" and produced eight wrong cards. A row records where a card went and what happened to it, not what the product contains, where in the product it lives, which product commit carried it, or why anyone decided anything. A blank cell is not an answer, an empty status means placed and not accepted, and a verdict that compares two lists asks for the lists rather than their counts. A derived cell is only as right as its source, so the source row is fixed rather than the copy. A feed row carries its state in the packet cell, a staleness card names the table and the column that would show product staleness, a queue row's action column is written for the reader, and a written record that names a packet beats a later-cut default. A decision line names who decided, and "owner" needs the owner's own record; lab numbers reach the state file, lab prose does not.

A card marked private is not a row that carries too little; it is a row that carries the state change and nothing that could stand in for the outcome. The verdict, the reasoning behind it, the timing of the relay and the shape of the return stay in custody, because a row that says which side was wrong has published the answer however carefully it paraphrases the reasoning, and the bridge is read by people the private card was never sent to. A public row states the requirement and the observable defect. If the sentence being asked for needs a symbol, a path, a revision, a caller count or a branch name to be true, the sentence belongs in the private return and the row gets the requirement instead. The reason is not that rows drift: a person asking for proof reaches for the most precise form of it, and the most precise form is almost always mechanism - three times in one week that reach was the defect, and each time the sentence had been asked for by someone who wanted the row to carry the proof. A note under `docs/bridge` is reviewed the same way before it is pushed: a new or edited note is cleared like a status row, because the three public-copy leaks of 2026-12-24 were all new prose and not one of them was a row. Where it is not obvious whether a phrase is a coordinate, the test is not whether it sounds technical but whether it lets a reader find the code: a product's name and a tool's name stay, because neither takes anyone to a file; a revision, a path, a line number, a symbol or a count of callers goes. So a private card's open row says that it closed, who integrated it and which tree, and a reader who needs the rest asks custody. Incident: 2026-12-23, the wireframe card cut at 16:37 was marked private, and its `DISPATCH.tsv` row printed the chosen outcome, the technical reasoning behind it, the relay's timestamps and the shape of the return; the lab read the row and asked for the state alone. This is a different case from the withdrawal in 25: that row denied a disclosure the desk had made, this one made a disclosure the desk had decided not to publish.

Revision 38 recorded the private-reference rule as history on 2026-12-25 04:02; it belongs here as the rule it is. A public row may name the packet pin, the lab, the target tree and the state, and a status cell says `private send carried` or `private send pending`; a base sha, a source file's sha256 and a product path belong to the private assignment and to the clearance note, where they already are, because a prefix of a digest in a public cell discloses what the whole digest would. A status cell carries one state: a row that says both `dispatched` and `awaiting the send` leaves the reader to decide which is true, and that is not a state. Incident: the turn-147 dispatch row published the product base prefix and a source file's sha prefix inside its status cell, and the card flow caught it in the card's own text; the same rule then kept a landed card's product commit out of a public cell on the night of 24 December.

The same rule binds the clearance note, which is public too. A public row - `DISPATCH.tsv` or `CLEARANCE.tsv` - says that the card exists, its packet pin, the lab and the state; it does not say the private payload's file name, its byte count or its sha256, and it does not carry a digest that has to be compared against an archive member to be understood. Those three fields live in the delivery message and in the payload's own `AUTHORIZATION.txt`, which is where the lab reads them: a lab verifies from the message it received, never from a public file. A row that names them is worse than redundant, because a public digest that matches nothing the lab holds reads as a broken delivery rather than as a public file that should never have carried it. Before 2026-12-25 12:08 the desk wrote the payload's name, bytes and sha256 into 28 `DISPATCH` status cells and 28 clearance notes; the cells now read `private payload, see the delivery record`, the notes keep the lab and the packet pin, and the earlier text is recorded here rather than in a rewritten history. Incident: i2i read the 19 in2 rows and 6 of the 8 1ns rows and found both the payload identity in public text and, by then, digests that matched no archive member at all - the payloads had been rebuilt after the rows were written.

The same rule binds a peer message id. A peer id is the join key to a private exchange: it resolves in the peer record,
not on the bridge, and a public row that carries one says "a private message exists under this id" - which is the class of
reference this rule already keeps out of a public row. The id belongs where the private record lives, which is the desk
record and the delivery message. The public row carries the state change and, in words, that the item was answered; when a
private exchange happened is provenance, and provenance is not public - no minute, no date, no id. A newer rule does not
create clearance: a rule that licenses by implication what an older boundary forbade is worse than no rule, because the
next filing cites it. Incident: 2026-12-26 04:42, the desk filed two returns with the ids in the rows while the same night's
i2i exchange was closing a public row that pointed at private correspondence; the ids came out before the patch was
handed over, and no public row in the tree has carried one since the count was first taken at zero.

Archive: 21, 74, 85, 86, 108, 118, 132, 140, 157, 179, 181, 184, 201, 209.

## 24. The desk cannot run Mac, and a Mac claim is not a desk claim

The desk host runs Linux; a Mac command names its runner user and covers every runner, and a Mac claim stays `NOT_RUN` on the desk with its prerequisite named. A `Run` section that globbed one module is the same defect in miniature. The desk's own limits are stated rather than worked around: a lost toolchain is reinstalled by one recorded command, a page is read from the rendered DOM because the accessibility tree is outgrown by the payload, and a row that needs a file too big for the box is a design order rather than a card. Authority for what is on the bridge is the placement report and the peer record rather than a page read, and a case that genuinely needs a page read goes to main.

Archive: 9, 17, 29, 42, 70, 103, 137.

## 25. This file: numbering, revisions, and where the archive lives

A new rule enters only by absorbing an older one. The file does not grow by appending: if a subject is already governed, the new sentence goes into the rule that governs it, and a numbered section is added only when no existing rule could carry the obligation without becoming two rules. When a rule does absorb another, the absorbing section says which number it took in, so a citation of the older number still lands somewhere that explains it.

Numbers are never reused and never renumbered, because citations resolve by number. An absent number is listed as absent, with the reason, in one line at the top of this file. Revisions live in `docs/bridge/DESK-RULES-REVISIONS.md`; history is not rules and does not belong in the file a person reads. Every archived section keeps its number, its text and its incident, and a rule in this file that has no archive entry is a rule with no reason and does not belong here.

Archive: the file's own preamble and revision log.

This section carries what was rule 26: A record corrected because something leaked says plainly what the earlier revision carried and what became of it: what was public, when it was removed, and that the history was not rewritten. Silence about a past revision is not a fix, and "never public" is a claim about history that no gate can check, so a row may only deny a disclosure when a check that could have found one was run and came back empty, and the row names that check. Incident: 2026-12-23, the wireframe card's withdrawal row said its coordinates "were never public" when the card's first revision, its first rows and its first packet had carried the source path, the digests and both values, and the lab had read them at 15:02 and reported it. A row that denies a disclosure we made is worse than the disclosure, because the next reader uses it to decide whether to trust the rest of the ledger, and the lab that caught it correctly is told it misread something it did not misread.
## 26. A cut directory is named for the minute it was cut, and the commit proves it

`packets/dia-<date>-<HHMM>/` names the cut, so the four digits are read as the time the desk cut the card: croupier's "cut in
the last two hours" measure subtracts them from the clock, and a name that is wrong turns that measure into a negative age
that nothing flags. The name is therefore derived from the commit that adds the directory, not chosen in advance: a cut is
written, committed, and the directory's minute is the commit's minute, within the couple of minutes it takes the commit to
land. `dia-20261225-0355` was added at 03:57:21 and `dia-20261225-0722` at 07:23:02, which is the shape the convention has
always had; `dia-20261225-1130` was added at 07:39:51, 3 h 51 min behind its own name, and read as a cut that had not happened
yet. A directory that is already cited by a row is renamed rather than left misleading, and the row that cites it says the
name changed, why, and that nothing was sent from the old path; a directory that cannot be renamed carries a `cut_at` line
naming its real minute and the fact that its name does not. Incident: 2026-12-25, the 1130 directory held one card
(`in2-228-r4`) that had not been sent, and the only thing its name had measured was a time the desk had not yet reached.

## 27. A card that does not name its base is not a card

A card's SPEC.md carries a `Base:` line naming the tree and the commit the work sits on, because a return that names no
tree cannot be routed: the reader has to guess where the work belongs, and a guess is what this desk exists not to do.
The line is required at cut time, not at return time - a card cut without it is invalid and goes back to the cutter
before it is sent, because the base is a fact about the cut that nobody can recover afterwards. Nine cards returned
on 2026-12-20 and 2026-12-21 (`gorav-absence-claim`, `gorav-atomics-export-use`, `gorav-declared-count`,
`gorav-look-count`, `gorav-maxdim-inconsistency`, `gorav-playbackcore-blob`, `middots-manifest-row`,
`middots-main-sha-ref-binding`, and the ones cut beside them) say `Project: gorav` or `Project: middots` and name no
base; their dispatch rows stay red for a missing target tree, and the fix is the card schema, not the gate. Writing the
project name into the tree cell would be the desk answering a question the card did not answer.

## 28. A patch carries its base and the minute it was cut, and is re-cut if the base moved

A patch cut against an older tip is stale the moment the tip moves, and "it is ready and waiting" is not the same
as ready. Measured on 2026-12-25: the delivery tip moved four times in one day, and two gate fixes that had been
cut and left waiting had to be cut again before they could land. So every patch is written beside its base commit
and its cutting time, and at the moment of landing the base is compared with the current tip: different means
re-cut, not re-use. A patch that cannot say which tip it was cut against cannot be landed at all.

## 29. A patch whose code hunks are absent from the tree is asked "is it already in" before "does it fit"

A patch's code hunks can be missing from a tree for two opposite reasons: the patch does not apply, or the patch
has already landed. `git apply --check` names the files it would fail on, and that answer settles it: if the
failures are only record tables, the code is already in and the patch needs nothing. The cheap test is a grep for
a phrase from the patch's own added text. Measured on 2026-12-25: a wording patch was treated as stale and a
re-cut was ordered, when it had landed hours earlier and was an ancestor of the tip - the re-cut was unnecessary
work handed to another seat for a patch that needed nothing.

## 30. An assertion is written only with the place it came from

Before an assertion goes into a gate, the thing it asserts is shown in the tree, with the file and line that show
it. Measured on 2026-12-25: "the wrapper is called from one place" was carried over from a sentence rather than
from the source, and the source had three call sites - the compile call, the build-tests call, and the install
call. A patch cut against that sentence would have produced a gate that fails on the tree as it is, or worse, a
gate shaped until it passes and therefore guards nothing. The rule is not "measure twice": it is that an assertion
without a source is a hypothesis, and a hypothesis belongs in the question, not in the gate.

## 31. The verdict rule is a debt, not an achievement

Measured 2026-12-25, coverage since the record baseline: landings 101, verdict files 4, tied by file 0, untied by
file 101, tied by declaration 1. The rule "every landing carries its own verdict" is right and it is applied in
two of a hundred and one landings. It is recorded here as a debt with its number, because a rule declared and not
counted reads as done, and this one is not done: the next person to write "we require a verdict per landing"
should read the count first.

## 32. A red count is the instrument's number until the instrument is pinned

Same tree, same error count, same exit status, and two versions of the measuring instrument moved red from 3 to 2
and cascade from 20 to 23. So "N red" is a fact about the instrument as much as about the tree, and until the
instrument's own identity is pinned per run, a red count is not usable as a gate. What a gate may use: the exit
code, and the list of files the run names. A count is reported beside the instrument's identity, never alone.

## 33. A lab's message to us is correspondence, and correspondence is paraphrased

A lab's sentence arrives as data, and a public record is not where it can live. It can be paraphrased there. It
cannot be quoted without clearance that names it. The rule that produced the opposite was ours: the header of
`RETURNS-IN2TINCT.md` said the lab's sentence is quoted first, verbatim, so a quotation read as the file's
format rather than as a disclosure decision, and on 2026-12-26 a returns row carried a peer sentence in full
for that reason. It was replaced with a paraphrase the same day. The record keeps the facts, the day and the
receipt; it does not keep the sentence.

The first version of this rule was too coarse, and 1ns caught it the same night: a paraphrase may carry the
desk's own dates and the card's facts, and it may not carry when a private exchange happened, who answered whom,
or that we asked a question privately. Timing is provenance too. A row that needs a date to place it takes the
desk's own date for the row, never the exchange's.

## 34. A cell carries the meaning its column names, and a note that does not fit is moved, not squeezed in

A row 98 date cell read `2026-12-23 PACKET_MANIFEST digest withheld (private packet)`: a date column carrying a
disclosure note, and a reader looking for the evidence found it in the one place they had no reason to look. The
fix is not to drop the note and not to widen the column. The note moves to the cell whose column names it. The
same test applies to prose above a table: when the prose described eight columns and the table had nine, every
column reference read from the prose was one cell out. A column's meaning lives in its header and nowhere else
(2026-12-26, main).

## 35. Every card carries its file, its station and its new-file answer

A card that names no file cannot answer its own landing question, and the batch that produced this rule shows it: over the
54 delivered card texts measured at 2026-12-25 21:40 +03, `station` appears 0 times and
`neighbour`/`komsu` 0 times, and none of the 6 cards open at that moment carried any of the three lines. So every card
carries `file:`, `station:` and `new file:` above its ask: the one file it changes, by path; the module that owns that file,
named the way the product names it; and `no`, or `yes` with the neighbour whose naming, header comment, imports block and
`// MARK:` order the new file copies. A card whose change is a patch-shaped Swift file is returned rather than cut, a new
file without a named neighbour is returned, and a card that names no file is not a card yet. It is a shape requirement,
not a quality one: a card can carry all three lines and still be wrong about the code, and that is a separate review. What this rule cannot check: that a new file copies the neighbour it names, the station's line
band (which lives in `CODE-STRUCTURE.md`), and what "patch-shaped" means - so a card carrying all three lines is
shaped, not proven. From 2026-12-26 the cut gate reads the three lines: `tools/check-card-shape.py` refuses a card cut on
or after that date that lacks any of them, names the line it lacks with what the card's own base snapshot says about the
file and the module, counts the cards cut before that date that lack them rather than listing them (the count is printed,
because a list is a place a new card can land), and is red rather than green when a card's base snapshot cannot be read.
The number is the next in this file's sequence; archived section 35, the branch a Workers Build targets, is a different
namespace and stays archive-only.

Archive: none. The reason is the measurement in this rule, not an incident.

## 36. A tool's exit code is not evidence that the tree changed

`git apply` read a six-insertion cut, decided it was already applied, skipped it, said so only in a verbose log and exited
0, and the tree was unchanged. A green exit that did nothing is the same family as a landing that declares a verdict it
never measured: the exit code says the tool ran, not that the work happened, and the reader who trusts it records a change
that is not there. So a patch is applied and the result is then diffed against the cut's own declaration, in the same step:
the added lines, the removed lines, and the paths the cut names. The same cut applied with `patch -p1` carried the six
insertions and zero deletions it declared, and that diff is what made the application real. An applied diff that does not
equal the declaration is refused, and the tool that applied it is named in the refusal, because "it exited 0" is a report
about the tool.

Archive: none. The reason is the measurement in this rule, not an incident.

## 37. Ask which mode the routine path calls before trusting what it reports

Two invocations of one gate disagreed about that gate's own allow list, and neither was lying. `tools/check-bridge-no-source.py`
re-measured every allow-list row in full-tree mode and only the rows on the pushed paths in `--changed` mode; the push path
calls `--changed`, so 61 rows excusing files this tree does not have were invisible to every routine run and visible only to
the mode nobody ran. The cheap mode was cheap by construction and blind by construction, and the blind one was in the push
path - so the expensive truth never ran where it mattered.

So a count is reported with three things in the same breath: the mode, the invocation and the count. `list=0` from
`--changed` and `list=61` from the full mode are both true on the same tree, and the pair is the finding. A number without
its box is a report about the box.

The general form: before trusting what the routine path reports, ask which mode the routine path calls - and if the answer is
"the cheap one", the routine is measuring the cheap thing. Both modes now measure the whole list, and its findings ride as a
debt that may only shrink, so the expensive truth appears on the push line instead of waiting for someone to run the gate by
hand (2026-12-26).

Archive: none. The reason is the measurement in this rule, not an incident.

## 38. A card's source reaches a lab as one filtered project packet per pin, and cards travel separately

Block 2536 took product source off the public bridge, and with it the carriage every earlier card relied on: a card cut
before it can be written perfectly and still be unsendable, because nothing in it carries the bytes a lab needs to resolve
its own paths. The shape that works is one filtered project tree, cut once per pin and sent privately to each recipient: an
archive pinned to a commit, a manifest of every path with its bytes and sha256, and a commit inventory so the receiver binds
the tar to the commit rather than to the archive's own manifest. Cards, witnesses and private assignments travel beside that
tree, one message per card. They are not cut into it. A whole-repo archive was refused and a single file was refused, and so
was every per-card slice sent tonight, which is what makes this a rule rather than one option among several.

The reason is not economy, and it is the paragraph that stops the next seat from re-cutting. A card that asks for a census,
a count or a call-site inventory cannot be verified from a packet whose contents were chosen by the same grep the card asks
the lab to check: the lab would be certifying a boundary it never saw. Four cards went out tonight as per-card slices and the
receiving seat refused all four, on a card whose whole question was every reader of a value at the pin. A slice is a packet
in which the desk has already done the searching the card asks the lab to do.

So the packet's boundary is the project's source at the pin, not the card's root: every source file and every test, plus the
package the card patches. What stays per card is the three things that carry instructions and must not be shared between
cards: the card text, the witness, and the private assignment.

The five attachments, and what each one is for:

1. The project tree: the project's source at a commit, filtered by class rather than by card, with repo-relative paths kept,
   so a path the card or the lab's own search names resolves inside it exactly as it resolves in the product. It carries
   every source file and every test, which is what makes a census, a count or a call-site inventory checkable at all.
2. The manifest: one row per archived path with bytes, sha256 and the git blob it came from, so a lab shows the tree it
   unpacked is the tree that was cut, without a second channel to ask.
3. The commit inventory: the tree listing of the same commit, so the tar is bound to the commit and not only to the manifest
   that travelled beside it.
4. The card text: the delta, the acceptance condition, and the base the card was measured against.
5. The private assignment: what to apply, on what base, and what not to touch. It is the only attachment that carries
   instructions, and it carries them because the public card cannot name a private pin. It also carries the coordinates,
   and where the same line sits at one number in the packet's tree and another in the product's own main, it names both
   and says which tree each belongs to. A packet without that sentence gets the coordinate wrong in the direction that
   looks right: the lab edits a line that reads identically and is not the line the card measured.

A witness the tree does not already hold travels with its card and the assignment names the file; a witness the tree holds is
named by path and not carried twice. Two archives holding byte-identical files ask the receiver to reconcile two copies of
the same bytes, and that is worse than naming the path.

Three roles, and none of them does another's. Ops cuts the tree from the private source, pins it to a commit and reports the
counts. The desk writes the card and the private assignment, and checks every path the card names against the pin. The i2i
seat sends. The tree, the manifest and the commit inventory travel once per pin to each recipient; each card then travels as
one message carrying its card text and its private assignment, plus its witness when the tree does not hold it, inside the
five-attachment and twenty-megabyte limit. The desk does not cut the tree, and the seat does not assemble the packet.

Exclusions are named as classes rather than as a list of files, and each class carries its one-line reason in the manifest
header: other products' trees, build output and binaries, vendored archives, secrets and personal data, and licensed material
whose licence does not travel. A manifest that only lists what was left out leaves the lab unable to tell a boundary from an
omission.

An exclusion pass that removes nothing says so and shows the census that proves it. An empty filter that reads like a filter
that worked is worse than no filter: the wider tree cut this morning carried 138 binary members, 19 files with machine-path
indicators and six with URL userinfo under a note that said filtering had removed nothing, and the receiving seat found all
of it before the packet went anywhere.

Two properties are cheap at the cut and expensive afterwards. The tree is pinned to a commit and never regenerated: a re-cut
is a new archive with a new sha, never the old archive rebuilt against a new base, because the manifest's identity is the sha
of the bytes that were actually sent. And the counts are reported before packaging, because a packet whose size nobody
predicted fails at the attachment limit after the cut, the pin and the manifest are already done.

The ask that comes before the packet is held to the same standard, because the ask is the packet's contents a few minutes
early. A path the desk names to the assembler is checked against the pin before it is named: one ask carried two runner paths
that do not exist at that pin, read off a different tree, and the assembler spent a cut discovering it. A wrong path in an ask
is a wrong packet, and it is the same defect as a stale line number, one layer out. So the file a payload line names is
checked against the card's own gap line and against the pin, and a list that names a plausible file in the right area is
worse than a list that names nothing, because nothing gets asked about it.

Archive: none. The reason is the measurement in this rule, not an incident.

## 39. A card is asked once, per card, whether each of its lines may stand on a public bridge

Before a card is cut, every line the desk writes is asked one question: can this line stand on a public bridge? The
card and the packet path are public; where the product is, is not. When a line cannot answer yes - a product ref, a
file sha, a byte size, a line count, a product path - the card is produced in two forms together: a public form that
names the target and says its coordinates travel on the private channel, and a private form that carries the values.
One form cannot be both public and complete, so a single form is half a card. On 2026-12-26 a card landed on the
bridge carrying the product's ref, the file's sha256, its byte size and its line count in its SPEC and again in its
target table, with the intake sentence carrying a fifth value one layer out, because the question was asked of the
card as a whole rather than of each line, and the clearance measures had judged the packet's integrity rather than
its content. The launcher's public copy does not verify the private coordinate, and the card says so in one
sentence: a check that cannot see the value must not read as one that saw it.

Archive: none. The reason is the incident in this rule.

## 40. A patch asserts that what it applies onto exists on origin, not in the clone

A patch carries a base, and the base is a claim about origin: the bytes it applies onto are there, at the ref it
names, whatever the cutting clone happens to hold. A clone's HEAD is evidence of what the cutter read and never of
what the applier will find, so the base comes from `git ls-remote origin refs/heads/main` at the cut and the patch
report carries that line. A stale local ref once produced a whole report against a tree nobody else had, and in the
same clone a `git checkout -B main origin/main` moved to a ref that was not origin's tip. The sentence the desk
writes with every patch: "a patch asserts that what it applies onto exists on ORIGIN, not in my clone."

Archive: none. The reason is the incident in this rule.

## 41. The seat that pushes to a delivery tree writes the landing, in that commit

`landing_commit` was empty on all 1,059 rows on 2026-12-26, and the reason is not that people forgot: nobody owned
the column. The dispatcher cannot know a landing; the seat that lands does not open the table. So the owner is the
seat that pushes to the delivery tree, and the rule is one line: **the push that closes a card writes that card's
name and that push's commit into `docs/DISPATCH.tsv` in the same commit, and no row may say `landed` without both.**

It is bound to the mechanism, not to memory: `tools/check-landed-claims.py` refuses a row whose status says landed
while its landing commit is empty, and names any row that carries a commit while its acceptance cell says otherwise.
An empty column is not a defect and not a lie - it is an unowned column, and the difference matters: a defect is
something someone should have done, an unowned column is something nobody was asked to do.

## 42. A column is born with an owner or it does not enter the table

Measured on 2026-12-26: `docs/DISPATCH.tsv` carries 22 columns and one of them, `landing_commit`, is empty on every
one of its 1,059 rows; a further twelve are filled on fewer than a quarter of the rows, and the cards this desk
handed to triage that night had no `target_tree` at all. The table was being read as a record while half of it was a
template. The rule is one line: **a column either has an owner the day it is added - the seat that writes it - or it
does not go into the table.**

An unowned column is not a defect and not a lie; it is an unowned column, and it is worse than a missing one,
because a missing column cannot be mistaken for a record. Every count this desk got wrong today started with a
column nobody was writing.
## 43. No check may print NOT_RUN and exit 0

Three times on 2026-12-26 the same shape turned up: a check that could not read its input said so in words and then
exited clean - a packet harness whose pin path resolved at no commit printed `NOT_RUN path withheld` and exited 0, a
landing column nobody wrote read as a record, and a chain of six landings ran with no landing assertion at all. The
common point is not carelessness: in each one the absence of a check looked like a check that passed.

So the exit code carries the verdict, not the sentence: **0 means judged clean, 1 means judged red, 2 means the run
could not judge, and 3 means NOT_RUN with the missing input named.** A run that prints NOT_RUN and exits 0 has told
two different stories, and the reader believes the code.
## 44. Acceptance is never derived from a commit subject

A card id appearing in a commit subject is a *mention*, not an acceptance. Only an explicit landing statement
counts: the subject says the change landed, or a return record carries a verified landing. `STATE:`, `Inbox:`,
`inbox:`, `records:`, `docs/BACKLOG:`, `Merge lane/...`, receipt subjects, "open on the bridge", "not on the
delivery branch" and "desk note" are records; they never accept a card.

Retroactive: every acceptance backfilled from the commit-subject listing is marked `derived-not-verified` rather
than accepted - 42 rows, all of them in the ten-day-and-older bucket. Nine of them name a commit that says the card
did not land; the other thirty-three name a change and still need the tree check.

The other 225 backfilled rows do not come from commit subjects: 121 from `RETURNS-1NS.md`, 61 from
`RETURNS-1N2TINCT.md`, 33 from `docs/bridge/CLEARANCE.tsv`, 10 from `docs/bridge/CLAIMS.tsv`. A return record or a
clearance record is a source; a commit subject is a hint. That distinction is the point: the table is not
untrustworthy from end to end - one of its sources is, and a source can be fixed.

Why the rule exists: a derived label is a guess, and a guess standing where an acceptance stands produced a 45-card
list of which at least nine were provably not work that ever landed. The evidence rows that name which commit each
derivation rests on travel on the private channel, because they name product revisions.

## 45. A clearance is a ledger record, not an authority, and it does not travel with a ref change

A clearance says one thing: the card's public half was checked at one exact ref. It is not permission to run a packet
and not permission to share one, and a change of ref ends it - only a human row that says the clearance was granted
again at the re-cut carries it forward, and that row is a record, not a rule.

The control is in the same place as the rule, because a rule with no control is a statement of intent: a row whose
cell says cleared while no clearance exists at its pin and no human row granted one is named `CLEARANCE_STALE_REF`
and the gate is red. Measured on 2026-12-26: the cell was the only place a stale label could live, and the tool that
derives the column had been reading the label as if it still meant something at a ref it was never given for.

Until this rule, the sentence lived only in a tool docstring that cited "rule 29", and rule 29 is a rule about
patches - a citation that pointed at the wrong rule. A rule whose number is wrong is a rule nobody can rely on.
## 46. A rule number is permanent: it may be retired, never reassigned

The clearance rule was added as 29 on 2026-12-23 and by 2026-12-26 rule 29 was a rule about patches, because the file
was renumbered and the clearance rule lost its number - the rule it describes is now 45. For three days a tool
docstring cited 29 and pointed at a different rule, and nothing in the text could show it.

So a number is an identity: two rules may not share one, and a retired number may never be given to another rule.
Retirements are recorded, one per line with a reason, in `tools/rule-numbers-retired.txt`, and the control
`tools/check-rule-numbers.py` refuses a duplicate number and refuses a retired number that has come back. It is
measured both ways: a planted duplicate is named and red, a planted retirement is named and red.

The file also reports what it finds today: numbers 1 to 45 in use except 10, which no rule claims and no retirement
records - a gap is not a retirement, and calling it one would be the same guess this rule exists to stop.
## 47. A card whose record was destroyed is not closed

A card whose packet record is gone cannot be judged: it is not accepted, not landed and not open. It is
`unjudgeable`, it enters no total - not a count, not a percentage, not a denominator - and it is not to be
resurrected without new evidence. Measured on 2026-12-26: two cards lost their payload to a cleanup, and the choice
was between calling them closed (a decision nobody made) and leaving them open (work nobody can do).

The fault behind it is the deletion, not the label: **a cleanup may not delete a packet that carries an open card.**
`tools/check-cleanup-open-cards.py` reads a commit's deletions, resolves each deleted card to its row, and refuses
when the row is still open - measured both ways, a deleted card with an open row is red and four deleted synthetic
cards with closed rows are not.

The sibling of rule 46: an absent record is not a decision, and an unrecorded retirement is not a retirement.
## 48. The ledger's most important number is how many cards entered the product, not how many there are

Main, 2026-12-26 22:01: "bir defterin en onemli sayisi kac kart var degil, kac kart urune girdi." A count of rows
says how much paper the desk holds; the count that matters is the cards whose change is in a product tree. So
`accepted-pending-landing` is not one number: it is at least two, and they are different work.

- a card whose change is in the product and whose row carries no landing commit is a **ledger** fault: the product
  already has it, and what is missing is the record;
- a card whose change is in no product tree is **product** work, and it is open however old the row is.

The first attempt at this split counted cards named by a commit in a product repository whose message carries the
card's name: 39 of 219 named, 177 named by none. That second number was withdrawn the same evening because it is a
measure of absence wearing a count's clothes - a change lands without its commit naming the card, so "no naming
commit" says nothing about whether the product took it.

The measure that stands is the file, not the name: a card's packet names the product paths it touches, and each
path's last change in a product tree is a fact. `tools/card-product-touch.py` reports three fields over the 219
pending rows - moved_after_cut=17 (the product has the files, the row has no landing commit: ledger work),
never_moved_after_cut=27 (product work), unmeasured=175 - and the unmeasured field carries its own breakdown rather
than being folded into either bucket: 143 packets name no product path, 23 name paths in no tree this box holds,
5 exist only in the archive copy (one import commit, no product history), 4 rows have no cut date. Matching the
packets' file names against the trees gained nothing: of the 143, none matched one path uniquely.

**Beside a number, say what it does not count** (main, 2026-12-26 22:07). The withdrawn 177 did not count commits
that fail to name the card. The unmeasured 175 does not count a single card as untouched. A number that arrives
without the sentence about what it leaves out reads as a total, and a total is the one thing a desk's count is not.

A row in `docs/CROUPIER.tsv` is not evidence for this. Its `path` is a path in the bridge, so it records that a
packet was placed here, not that a product took it: the first measurement of this split counted those rows and read
215 of 219 as landed, which measured the wrong tree entirely.

## 49. A pending count carries three numbers: measured, unmeasurable, and why

Main, 2026-12-26 22:13: "bundan sonra bir 'bekleyen' sayisi yazarken yaninda uc sayi duracak - olculen,
olculemeyen, ve olculemeyenin nedenleri. Tek sayi, bugun dort kez yaniltti."

A pending number is not one fact. Over the pending rows of 2026-12-26 the split was measured=44,
unmeasurable=175, and the reasons were 143 packets naming no product path, 23 paths in no tree this box holds,
5 paths living only in the archive copy, 4 rows with no cut date. Printed as "44" it would have read as "44 cards
waiting" and been wrong by a factor of five; printed as "219 pending" it says nothing about how much of that is
work, how much is record, and how much nobody can see from here.

The rule is rule 48's sibling and it is stricter: 48 says a number carries the sentence about what it leaves out,
49 says the leaving-out is itself counted, with its reasons, in the same breath. A total that hides its own
unmeasured part is the shape of every number that misled this desk today.

## 50. A fix to a field is not made until it is made in every tool that reads or derives that field

Main, 2026-12-26 22:18, on the desk's own sentence: "ayni alani tureten IKINCI bir arac varsa, duzeltme o aracda da
yoksa yine yoktur."

The incident: the re-grant check was given one rule holding both the shape of a ref and its equality with the row's
pin, and the commit that did it was reported as closing the split. It closed it in `tools/check-clearance-regrant.py`.
The clearance column is derived by `tools/sync-clearance-column.py`, whose `state_of` still accepted any full ref, and
1ns read the column on public main and said the two paths were still two. They were right: a field with two readers
had one of them fixed.

So a field's rule lives in one module (`tools/verdict_source.py`, `tools/clearance_state.py`) and
`tools/check-shared-resolver.py` refuses a tool that reads or derives it without importing that module, unless the
exemption list gives a reason. The gate covers every field the desk has split so far, and a new field is added to it
the day it is split, not the day it is noticed.

The corollary is about where a fix has to land to exist at all: **what is on public main is the only thing an
outsider sees.** A fix that lives in a lane, a branch or an unmerged clone does not exist for a reader, and a desk
that reports it as closed has reported the wrong tree. Measured 2026-12-26: the commit that was reported as closing the
split was an ancestor of public main and the peer could not resolve it, which was their clone being behind - but the
substantive objection underneath it was true, because the column's deriver had not been fixed at all.

## 51. An acceptance criterion that can be a command is a command

Main, 2026-12-27 10:51, on the card cut that morning: "bir kartin kabul kriteri, 'su dosyada su dize/komut var' diye
yazilabiliyorsa oyle yazilir. Yazilamiyorsa kriter henuz kriter degildir."

The incident is the measurement behind the rule. 838 rows carried `acceptance = unrecorded`, and when their packets
were read, 507 named a file with a line, a call site or a run claim; 243 named only a symbol or a bare file name; 44
named nothing; 44 had no packet text at all. The first count I produced said 180 / 47 / 567, and it was wrong for a
reason worth keeping: it read only the sections headed with the desk's own acceptance vocabulary, and 548 packets
carry their criterion under headings that vocabulary does not include. A criterion the desk's word list cannot find is
not a criterion a reader will find either.

So a card's acceptance is written as the thing that decides it, and when the thing that decides it is a file holding a
string or a command that exits on it, it is written that way:

    assert test grep -q returns-custody docs/bridge/RETURN-PATH.md

That line is a card's whole acceptance from 2026-12-27. It names a bridge file and a string in it, and a machine reads
it without knowing the card. `tools/check-packet-landing.py` already refuses a packet with no assertion or no reasoned
none, and its forms are `assert symbol`, `assert test`, `assert file` - the symbol form is the weakest of the three and
is the one to reach past when a path and a command will do.

Three prose lines describing what a landed tree should look like are not an assertion; the same sentence as one
`assert test` line is. The difference is not style: the first cannot fail, and the second can.

## 52. A refusing rule is written with the legitimate work it must not refuse

Main, 2026-12-27 10:56: "yeni bir REDDEDICI kural yazarken kapiya once 'bu kural bugun var olan hangi mesru isi
reddeder' diye sor, ve o isi kapiya bir test olarak koy."

The incident is three in one day. The no-source rule refused a product path in a public record and held 25 card
cells red for naming the files they are about. The near-miss redaction rule refused any diff that removed a line, and
the desk's own manifest update was refused as a redaction attempt. Both were written against the shape in mind rather
than the shape the tree takes, and both were caught by the desk's own work hitting them rather than by a test.

So a gate that refuses carries two arms: the thing it must refuse, and the work it must let through. The second arm is
not a courtesy - without it, a tightening that sweeps history, refuses a manifest update or blocks a card's own cut
goes green, and a gate that refuses everything is a gate everyone routes around.

Where the arms live: the gate's own test file, named in its output. `tools/test-check-cut-is-queued.py` carries a
near-miss that must be red and a clean cut and a proper redaction that must pass;
`tools/test-check-bridge-no-source-record-paths.py` carries a cell dated today that must be refused and a row dated
before the rule that must not.

## 53. A path is a path

A revision that appears inside a directory name is part of the path and stays, because the lab walks that path to reach the snapshot it names; the same revision is not also written into the sentence as a coordinate. Naming the path and naming the revision are two separate acts, and only the second one is refused. When a command is the evidence, the command stays but the product path inside it becomes a placeholder, and the row says what the placeholder stands for, so the command is still runnable against a reader's own checkout. The gap this closes was found the expensive way: a row that verified a snapshot could not say which snapshot without the directory name, and the directory name carries the revision it was taken from.

## 54. A source location is not an artifact

Three things look alike in a row and are not the same thing:

1. A file path with a line or a line range names a place in the product's source. It comes out, and the row points at the private assignment.
2. A bare revision names no file. It is opaque, and every file's revision in the tree is public anyway, so chasing it buys nothing. It stays.
3. A snapshot directory, a closure identifier, a fixture blob's hash - these name an artifact or a measurement input, not a place in the source. They stay, because removing them removes the record: a closure identifier says which set was measured, and a fixture blob is what makes a measurement reproducible. The cell says why it stays.

One row can hold two of the three. The test for each mention is the sentence itself: does this name a place in the source, or does it identify an artifact or a measurement. The first comes out, the second stays, and the third category carries its reason in the row, and that reason names the artifact's kind and the measurement it belongs to: a snapshot directory and the run it captured, a closure commit and the set it defines, a fixture blob and the measurement it feeds. A reason that says only that something is an artifact is an empty reason, and an empty reason reads green the way an empty gate does. The second category has a matching limit: a revision named together with a file is no longer a bare revision, it is a place in the source, and it comes out.

## 55. An accepted return names a writer and a landing seat, and the vocabulary says which kind of accepted it is

An accepted return is not inventory until two seats are named on its row: the seat that writes the change and the seat
that lands it. A lab returns a verdict, and a verdict is a finding, not bytes. So the acceptance vocabulary carries the
difference in words - `accepted-patch-pending-landing` when the packet holds the patch and only the landing is missing,
`accepted-verdict-no-writer` when the finding is accepted and no seat has been named to write it - and
`accepted-pending-landing` is historical, because one word carried both facts and told a reader the work was waiting for
a landing that did not exist. On 2026-12-28 thirty-two rows carried an accepted word in `status` or `acceptance` and not
one packet held a patch: the intake chain - a lab returns, someone writes the change, someone lands it - did not exist
past the first step, and the ledger read as a queue of work nobody had written. The gate is
`tools/check-accepted-has-a-writer.py`, dated from that day: it refuses a new accepted row with a blank writer or a blank
integrator, and it refuses the patch state when the packet holds no patch. A row it refuses is not accepted.

Archive: none. The reason is the measurement in this rule.

## 56. A count reconciles its denominator before comparing a definition

A count names its denominator, and the denominator is reconciled against the file before any definition is compared
against it. Count non-blank rows with the header excluded: a trailing blank line reads as a row and then as an empty
value, which is how a phantom cell is born.

The incident: on 2026-12-28 a count of 1,061 data rows came out as 1,062 because the file ends with a blank line, and
the phantom row then read as one empty acceptance cell. That produced a "missing" row, a proposed rule to count empty
cells as unrecorded, and a figure of 839 against 838 real rows. The counter was right the whole time; the denominator
was never checked. A wrong denominator does not look like a wrong number - it looks like a finding.

## 57. A line number is a measurement at a moment, and the card carries the moment

A packet's line numbers are true of the bytes they were read from and of no later bytes, so a card that cites a line
carries the moment it read it: `files/measured-at.txt`, one line, date, time and zone. A seat that opens the card
tomorrow re-anchors before cutting, because the card itself says how old its coordinate is. On 2026-12-28 the same
mistake arrived twice in one day: a card reached a seat with lines read eight days earlier and the file had moved - the
defect was real, already fixed, and described at a line the card could not know about. The card was not wrong at its cut
and it was wrong by the time it was read, and nothing on it said which of the two it was. The gate is
`tools/check-card-measured-at.py`: it refuses a card cut on or after 2026-12-28 that cites a line and carries no stamp,
it stays quiet on a card whose words carry no coordinate, and it counts the older packets it leaves alone rather than
passing them.

Archive: none. The reason is the two incidents in this rule.

## 58. A tool that writes and then fails is worse than one that fails before writing

A tool that writes and then fails is more dangerous than one that fails before writing, because its exit code is a
lie about the world rather than about itself: a caller that trusts it retries and duplicates the row, or stops a
batch halfway and believes it stopped before writing.

The only thing that caught it was a gate with its own fixture. Not a review, not a count, not a person reading.

The incident: tools/place-row.py carried a git helper that used `subprocess` from 2026-12-25 and never imported it.
Every place wrote its row and then died with NameError, for three days, reporting failure over a ledger that had
gained the row. Nothing was lost - no duplicate path exists in 15,047 rows and every commit in the window added
exactly the rows its message names - and that is luck, because nobody retried. Its own test, which builds a ledger
in a throwaway directory and reads the row back, was the only instrument that failed.

Archive: none. The reason is the measurement in this rule.

## Archive-only sections, and why

Two sections carry no doctrine rule above, and both are in the archive with their number, their text and their incident. The test is not whether a section is about the product. It is whether it tells a reader what to do next time, or tells them what was true once.

12, custody covers the C-level decoder path only, is a fact about the product that goes false the first time custody covers something else, and nothing in this desk will notice when it does. If custody's scope matters it belongs in the product's own documentation, where it can be wrong in public and be corrected.

35, the branch a Workers Build targets, is the same thing with a shorter shelf life: a doctrine file that names a branch goes stale and then misleads.

Everything else is a rule, including the ones that read like product decisions. 13 says a module that finds a timing sub-issue reports it and never repairs it, which is a standing instruction to a person. 18 says a row outside the module set leaves the backlog, which is a scope boundary that rows still arrive at. Both are now clauses in the rules above.
