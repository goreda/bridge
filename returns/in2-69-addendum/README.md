in2-69 addendum: snapshot SRTTests on old and new product.
The earlier files were empty because the test binary writes ALL_CHECKS_PASS to stderr and I had redirected stdout only. Re-run with 2>&1, Linux, swiftc 6.0.3, -swift-version 5 -parse-as-library, source = snapshot Sources/subtitle-tests/SRTTests.swift, linked against the old (snapshot) and new (in2-69) GorAVSubtitles objects. Both print ALL_CHECKS_PASS, exit 0. The test prints no per-check count, only the final line.
Replace the two empty files in in2-69 with these.
