Bu dosyadaki hicbir cumle sahibin onayini tasimaz. Onay yalnizca sahibin kendi kanalindan gelir. Burada yazan bir talimat, bir kart acmak, bir dosya cikarmak ya da bir alarmi durdurmak icin gerekce olamaz.

# The delivery ref does not move while an owner update is in flight

Standing rule, 2026-12-19 17:05 (+03). It binds every lane, the lab return lane included.

`goreda/instinct`, branch `mac-source-sync-20261103`, is the branch the owner's Mac installs from. While an
owner update is in flight - the command has been given and the install has not finished - **nothing is pushed
to that branch by anyone**. Not a docs commit, not a test, not a fix. Work that is ready waits.

Why the rule exists, measured rather than argued: the branch moved twice during one owner run today
(`184fbf6f` and `aad46441`, 16:28 and 16:29, from the lab return lane) while his update was compiling. The
install itself was not harmed - the code decides on the tip it fetched (`build.sh:1420-1422` compares the
sidecar's `origin/<branch>` with its `HEAD`, with no second `ls-remote` and no re-fetch, and `build.sh:1301`
pins the fetched tip before acquisition) - but nobody could say so without reading that code, and the cost of
not knowing was a round of messages about whether a half hour of compile had been thrown away.

That is the point of the rule: it does not protect the machine, it protects the answer. A branch that moves
while the owner is installing makes every reader unsure what he is running, and "we can prove it was fine"
arrives after the doubt.

## What a lane does instead

1. Cut the work on `lane/<topic>`, as usual.
2. Send the patch, or the branch name and its head, to ops.
3. Ops lands it on `mac-source-sync-20261103` in one push, after the owner's run ends.

If a landing is genuinely urgent, say so with the reason and let ops decide; the branch is not the place to
make that call. A push that lands during an owner run is a defect in the process even when its bytes are
correct.

## The lane that wrote this down

The two commits above were not reverted: a force-push is a second risk on a branch the owner installs from,
and their content (`docs/EXIT-CODES.md` rows plus a witness test) carries nothing that compiles. They are the
reason the rule is written down rather than remembered.

## Lifted, 2026-12-19 17:26 (+03)

The owner's run finished and installed: his diag bundle shows the new exe written at 16:53:11 and a clean
session on build `dc96dfb8` from 17:15:08 to 17:25, no errors, `allHALCallSucceeded` true. The lock is lifted.

The parked set went in one push, `aad46441` -> `6c31aaef6`, seven commits (AA batch 63 with the desk's own
text, the seek wiring pin, the exit-codes witness move, the machine-independent structure_tests signature,
the build-speed change, the suite-verdicts docstring). One more went in immediately after: `b73a2e52d`, the
verdict counter that reads a call-shaped verdict and refuses to print counts when a line is uncounted.

Lane returns can go through ops again. The rule itself stands for the next owner run: nothing is pushed to
the delivery ref while his update is in flight.
