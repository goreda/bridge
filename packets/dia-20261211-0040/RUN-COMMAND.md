# The run command

Every card packet points here instead of repeating a guess. This is the invocation the batch of twelve used at gorav main `5d90e4a7`, Linux Swift 6.0.3, revised after the 00:56 verdicts.

## 0. Make the output directory first

```
mkdir -p .build
```

Once, then reuse it for the whole batch. Do not delete it mid-batch: the module line writes the `.so` and the `.swiftmodule` into it and every test compile reads them back from there. On a clean checkout the later commands fail without this step, which is why it is step 0.

## 1. The module, alone: nothing else is linked in

```
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift
```

**Which files go in that glob matters, and it is the mistake that cost the 214 v3 and 215 v2 runs.** The card run builds the module from the card's returned product files; the base run builds it from the base exports. A card whose own returned `ASSParser.swift` defines the type its test uses, run against the pre-card file, reports the type as out of scope and that is not a finding about the test. State the sha256 of every file you put in the glob, in both runs.

## 2. The test file as a standalone runner, in one of two shapes

```
# shape A: the file declares @main (struct or enum)
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       <card>-tests.swift -o .build/<card>-tests

# shape B: the file has top-level code (main-tip test files such as
# SubtitleControllerTests.swift are written this way)
swiftc -I .build -L .build -lGorAVSubtitles \
       <card>-tests.swift -o .build/<card>-tests
```

`-parse-as-library` on a top-level-code file fails with "expressions are not allowed at the top level", which is a runner-shape error and not a defect in the card. That is what happened to 224's base run. Pick the shape from the file, and name the shape in the README.

## 3. Run it

```
LD_LIBRARY_PATH=.build ./.build/<card>-tests
```

## What the runner must print

- Success: `ALL_CHECKS_PASS n=<count>` and exit 0, where `<count>` is the number of checks that actually ran. A bare `ALL_CHECKS_PASS` with no count is not evidence.
- Failure: `FAILURES=n` and exit 1.
- A helper that logs only failures cannot produce a count, so a green run through it reads as zero checks. That is what happened to 221, and it is why the count is now required: a green nobody can count is not a pass.

## Two rules about the base run

1. A card whose test is meant to catch a defect gets a base run first, on the untouched file, so the test is seen failing before the change. A test that is green on the base proves nothing. 222 and 224 run in separate trees because both change `SubtitleTypography.swift`.
2. **The base run pairs the card's test with the base product. Never the base test with the base product.** The card's test file is the one that must be seen failing; the base test file ships for reference only, and a green on the base test proves nothing. Name both files with their sha256 in every run line, so no run can be read either way.
3. If the base run does not compile because the card's new API does not exist there, that is the red, and it is stated as exactly that: "base: does not compile, `<symbol>` absent from `<file>` sha256 `<sha>`". If the base run does not compile for any other reason (wrong file in the module glob, wrong runner shape, the base test instead of the card's test), it proves nothing and the card is not finished.

The desk does not run Swift and never claims it did; these lines exist so ops and the lab run the same command, and so the next batch does not rebuild the invocation from scratch.
