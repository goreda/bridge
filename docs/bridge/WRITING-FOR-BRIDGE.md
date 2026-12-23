# Writing for the bridge: notes

In a public document the evidence is the behaviour, and the reader who needs more asks for it. That line goes first because it is the one that costs a rewrite when it is learned at the bottom.

## Why it is first

Evidence usually means a coordinate: a run id, a sha, a file and line. That instinct is right in a lab return, a decision, a landing note or an inbox line, where the reader is inside the tree and a coordinate is what lets them check the claim. It is wrong in a public document. A public document explains a behaviour, and a behaviour needs no coordinate. A sha in one does not give the reader anything the sentence did not already give, except a pointer into a private tree.

2026-12-23: a SEATS.md section on reading a commit message back carried four gorav shas and said what each commit was. The section taught the behaviour correctly and leaked product revision metadata while doing it. The lesson survives whole without a single id: three commits landed with a message nobody typed, the failure is silent, the cost is a diff without its reason, the check is two seconds.

## The corollary: do not invent a coordinate either

A fake sha in a section that reads as evidence invites the next reader to check it and find nothing. Inventing one is not a fix for removing a real one. If a section needs something in a field to show a format, that is a different case and an obviously illustrative value is fine.

## Keep the evidence, privately

The commits stay in the private record, which is where anyone who needs to prove the claim will look. Removing an id from a public document is not permission to forget which commit it was.

## The class this belongs to

A page that reports success while having set nothing. Same shape as a compile verdict read as a test verdict, a checker passing a PR for a file that was never in it, and a commit message field that was never set because the dialog did not exist yet. When the failure is silent, the check is the only thing standing between the record and a claim nobody can reconstruct.

## The readback habit

Open the dialog, let the suggestion settle, type the field, read it back off the page, then press the button. Read the result page after. If the message did not take, write the reason into the file itself so it survives the message.
