# 1ns-225 CONF-global-sub-ass-override follow-through

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0055.

Target tree: goreda/gorav. Files: `Sources/GorAVSubtitles/SubtitlePlan.swift` (base export `files/base-SubtitlePlan.swift`, sha256 in `files/BASE-SHA256.txt`, 488 lines) and `Sources/GorAVSubtitles/SubtitleController.swift` (base export `files/base-SubtitleController.swift`, 100 lines). Test base: `files/base-SubtitlePlanTests.swift`.

## Base pin, and why it is not the main tip

`SubtitleOverridePolicy` exists only in in2-180's return. The main-tip plan export (`packets/dia-20261210-1405/1ns-220/files/base-SubtitlePlan.swift`, gorav 5cb5d9a) has zero occurrences of it, so the base here is in2-180's returned file, sha256 `f8d90a8469c92bdcc407653d933cc2f18a8f33692bb4b869a0d6adbd49d14dfa`. goreda lands in2-180 before this card can integrate. If the main tip already carries the policy when you take the card, run against the main-tip file and say so in the README; do not merge the two copies.

## Why this card exists

The row is LEDGER row 35: `[global] sub-ass-override=force`, configured at gor call site `gor@56181f76 archive/gor/Resources/vendor/mpv/mpv.conf:77`, state `none`. The policy type is returned (`SubtitleOverridePolicy` at `SubtitlePlan.swift:209-212`, its hash feed `feedOptText(overridePolicy?.rawValue)` at `:197`, its reports `droppedOverrideReports` at `:474-478`), but nothing in the product reaches it:

- `SubtitlePlanProducer` has no product call site. The only construction sites are in the test target.
- `SubtitleController` computes both content IDs with no policy argument: `:42` (primary) and `:49` (secondary).
- No file under `Sources/gor` or `Packages/gorav/Sources` reads the `sub-ass-override` key.

So today the configured `force` is invisible to every plan the product builds.

## Scope decision the desk makes here: the parse is pure, the file read is the app's

1. `SubtitleOverridePolicy(configuredValue: String?)` in the module: the seeded value `force` maps to `.force`; absent or empty maps to `nil`, which is today's behaviour. Any other non-empty value (`yes`, `no`, `scale`, `Force`, whitespace-padded variants you decide to accept) maps to `nil` **and** is reported as a typed finding, never coerced into a policy. State in the README exactly which strings you accept and why; do not invent mpv case-folding the bridge copy does not document.
2. `SubtitleController.init(overridePolicy: SubtitleOverridePolicy? = nil)`, stored, and passed to both `SubtitlePlanContentID.compute` sites (`:42`, `:49`). Existing call sites must compile unchanged.
3. The app side reads the seeded `mpv.conf` and hands the string down. Write that one-line diff at the point where the session/controller is constructed and mark it **NOT_RUN on macOS**. Do not invent the app path: name the file you found it in, or say the app read was not available to you.

## The module glob takes two files, and the number to match is 76

The card run needs **both** returned files in the glob: `SubtitlePlan.swift` sha256 `3842a55857391b1ae9b9604052fc7d317e77e2dc597a81432843e825ed4fa0af` and `SubtitleController.swift` sha256 `435ebcf6d1561fffb03aea5558f8538ea9358c772df417364869a37efeca4f16`. With only the plan file the card run is red, because the controller carry is the other half of the row.

With both, the counted run printed **n=76**, and that is the number this card matches. The README's "base suite plus 24 new F225 checks" is a description of the work, not a derivation: the file has 70 top-level `check(...)` statements and the rest come from the loop sites, so the count is stated as measured rather than added up. Say both files and the 76 in the return.

## Done means

- Tests F225-1..F225-8 in the plan test target: `force` parses to `.force`; absent and empty parse to `nil`; each unrecognized value parses to `nil` with its own reported finding; a controller built with `.force` computes a different content ID than one built with `nil` on the same track; the `.force` plan's `droppedOverrideReports` carry that track's tags while the `nil` plan's are empty; the `nil` content ID equals the pre-change value byte for byte (regression on the existing hash).
- The LEDGER line for row 35 with its evidence sha and the state it moves to, or the exact reason it cannot be filled.
- Run: per `packets/dia-20261211-0040/RUN-COMMAND.md`, with the command, PASS/FAIL counts and exit code pasted. A run on the untouched base comes first if your test is meant to catch the missing caller.

LIGHT on the lab side: pure module, Linux Swift 6.0.3. The app-side line is NOT_RUN with the reason, never passed.

Destination: goreda integrates on the gorav lane.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted. No credentials, no user data, no licensed fonts, no private source, no private tree paths.

Return the whole changed `SubtitlePlan.swift`, the whole changed `SubtitleController.swift`, the whole test file, the base exports you started from, and a README naming the run command and its output.

## Run command

See `packets/dia-20261211-0040/RUN-COMMAND.md`: module `GorAVSubtitles` built alone, the card's test file compiled with `-parse-as-library -I -L -lGorAVSubtitles` as a standalone `@main` runner, `ALL_CHECKS_PASS` and exit 0 on success, `FAILURES=n` and exit 1 otherwise.

waiting on: nothing; cut-ready 2026-12-11 00:58 UTC.
