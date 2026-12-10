# The run command, as ops ran it on 2026-12-11 00:44

Every card packet points here instead of repeating a guess. This is the invocation the batch of twelve used at gorav main `5d90e4a7`, Linux Swift 6.0.3, and it is the one to reuse so a card's test file needs no rebuild of the invocation.

```
# 1. the module, alone: nothing else is linked in
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift

# 2. the card's test file as a standalone runner
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       <card>-tests.swift -o .build/<card>-tests

# 3. run it
LD_LIBRARY_PATH=.build ./.build/<card>-tests
```

Convention the runner must follow, from the tree at that tip: each test file is a standalone `@main` runner, `check(_:_:)` is the real helper name, success prints `ALL_CHECKS_PASS` and exits 0, failure prints `FAILURES=n` and exits 1.

Two rules the desk added after the first batch:

1. A file that prints zero checks and exits 0 is not a pass. 223's `SRTTests.swift` did exactly that and the desk rejected it as a hollow green; the runner must count what it ran.
2. A card whose test is meant to catch a defect gets a base run first, on the untouched file, so the test is seen failing before the change. A test that is green on the base proves nothing. 222 and 224 run in separate trees because both change `SubtitleTypography.swift`.

The desk does not run Swift and never claims it did; these lines exist so ops and the lab run the same command, and so the next batch does not rebuild the invocation from scratch.
