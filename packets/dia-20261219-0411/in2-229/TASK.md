# in2-229 - a lifecycle mark answers what it did instead of silently doing nothing

Cut by docs/feed/feed.py at 2026-12-19T04:11:32+0300. Lab in2. Base snapshot:gorav-4b651d8d-modules@4b651d8d.
Gap: Sources/GorAVCore/DecoderInventory.swift:91 - a lifecycle transition that did not happen answers nothing: mark(_:_:) silently does nothing for an identity the inventory does not hold
Consumer: 0 call site(s) of the symbol in the product tree this round read (snapshot:gorav-4b651d8d-modules@4b651d8d)

## Acceptance

- mark(_:_:) returns MarkOutcome: applied(previous:), unknownIdentity, invalidatedSession
- a mark on an identity the inventory does not hold is named, not dropped
- a mark on an invalidated session is named, not dropped
- the previous lifecycle is carried on the applied case
- existing callers are unaffected: the result is @discardableResult
- register, snapshot, deregister, invalidateSession and every counter are unchanged

## Build and run

    sh run.sh        # or: cd files && swift run run

Expected: the test prints ALL_CHECKS_PASS n=9

Run: NOT_RUN here: no Swift toolchain on this host; the seat's run is the number

## Files

- `files/Package.swift`
- `files/Sources/run/MARKOUTCOME-tests.swift`
- `files/Sources/GorAVCore/DecoderInventory.swift`

Return path `returns/in2-229/`.
