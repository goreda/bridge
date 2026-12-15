# 1ns-324: synthetic harness truth checker

Python 3 standard library. The lab-authored synthetic corpus is the only tree used here. The checker reads UTF-8 test files, not product files. It never invokes the compiler, evaluates a test file, accesses the network, or runs any corpus example. `synthetic-swiftc` is an executable sentinel that would fail if run; `--swiftc` checks availability only.

Run the corpus and the exact CLI/status checks:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 verify_corpus.py
```

Read the wrapper's own status directly, without a pipeline. Run these two lines in a shell without `errexit`:

```sh
./run-check.sh --product-root synthetic-product --tests-root clean-tests --product-target ImaginaryWidget --swiftc ./missing-compiler-324
printf 'wrapper_rc=%s\n' "$?"
```

`MEASURED.txt` records the results from Python 3.10.12 on Linux. `corpus.tsv` labels all eight test files, including the clean tree. `verify_corpus.py` compares every row individually, checks that no row or file is omitted, and verifies the exact stdout, empty stderr, and exit statuses of the mixed scan, clean scan, missing-compiler scan, wrapper, missing-root scan, and unreadable-file scan.

## Rule readings and limits

- R1 recognizes direct compiler invocations in simple shell command lines and literal Python subprocess argument lists. The invocation must name a Swift path under the product root and use `-o` or `-typecheck`. Literal relative paths resolve from the test file's directory, without assuming a runtime working directory change.
- R2 recognizes a product read followed by indexing or slicing in Python. A full read used only for hashing is not a slice.
- R3 is a report-only heuristic: a Python assertion relates product text to a call to local computation. This is a review signal, not proof that the computation duplicates real logic.
- R4 accepts an import of any named product target, including `@testable` and scoped imports. Comments and strings are ignored. Conditional imports count as textual imports; this check does not establish that an import executes.
- R5 recognizes `swift build` scoped to the product root or a direct Swift module, library, or executable build using product Swift paths. Those commands count as R5 instead of R1, even with `-o`. A separate ordinary compile invocation in the same file can still produce R1. R5 alone counts as flagged, not as a violation or report-only finding.

These are static checks for representative forms. They do not resolve shell substitutions, generated arguments, runtime paths, Swift build conditionals, or arbitrary Python data flow. Non-regular or unreadable test files and symlinked test directories result in NOT_RUN rather than a partial green. No real tree or product behavior was evaluated.
