# in2-166 scripts/check-decls.py: whole-tree declaration scan, DUP and MISSING modes (pure Python, no Swift)

Issued by goreda 2026-12-10 09:53 +03, block dia-20261210-0100 C5. Base: goreda/gorav main 3bfae06 (tree read at 529a72b6). Owner: in2tinct. Full run, no pilot hold.

Why this card exists: there is no whole-tree scan for a declaration that is missing and none for one declared twice. The only checkers on main are scripts/check-audit-call-receivers.py (receiver type resolution, text level) and scripts/check-package-arg-order.py. Neither looks at duplicate or missing declarations.

Item: one new file, `scripts/check-decls.py`, standard-library Python 3 only, no Swift, no network. Two modes.

Mode DUP: for every SwiftPM target (`swift package dump-package`), list the top-level `type` (struct/class/enum/actor), `typealias`, `protocol`, `enum case` and free function declarations with their signatures. A name declared twice inside the same target is a violation and is printed with both file:line. A name declared in two `#if` branches that are mutually exclusive on the same platform is printed as `guarded pair, not duplicate` and is NOT a violation. Also report a duplicate target name in Package.swift and a duplicate dependency entry in the same target's dependency list.

Mode MISSING: macOS-only targets have no compiler here, so the mode has two parts. (a) Every target that builds on Linux: MISSING is the build result, printed with the build line, host, prefix, scratch and the exact command. (b) On the macOS-only targets (GorAVEmbeddedShell, GorAVMetalPresenter, the GorAVMacShell parts) only one narrow, named class is reported: a use of `Name(` or `Name.` where `Name` is never declared anywhere in the tree and is not in the declared system-framework allowlist. Every such line is printed with `NOT BUILT, heuristic` and the mode claims nothing beyond it.

Output: one line per target, a final PASS or FAIL line, and exit codes like scripts/check-audit-call-receivers.py: an unresolved item lowers the exit code, and the allowlist lives in one place with a written reason per entry.

Mutation evidence, pasted into the return, all four must fail the run: an added duplicate struct, an added duplicate function signature, a duplicate dependency in Package.swift, and an undefined type name used in a macOS-only file.

Done = `python3 scripts/check-decls.py --mode dup` and `--mode missing` both run on a clean clone of main, the run log is pasted, and the four mutations each turn the run red. The same two commands on unmodified main pass, with the macOS-only heuristic lines listed.

Rules: script only, no Swift edits, no Package.swift change beyond nothing at all. Do not invent an allowlist entry for a real gap: every entry names why the symbol is external. No private tree paths in the return.

Return: returns/in2-166/ with the whole script, the run logs and the four mutation logs. Label every claim EXECUTED or NOT_RUN with its prerequisite. Platform: Linux, Python 3 standard library.
