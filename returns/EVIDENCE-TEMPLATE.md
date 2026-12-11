# Evidence template - every return carries this as EVIDENCE.md

A return counts only when its directory holds `EVIDENCE.md` in this shape and the files it names hash to what it says. `python3 tools/check-return-evidence.py returns/<id>` prints one verdict line and, with `--lane`, opens `lane/<id>` only after a pass. No evidence, no number: this is the lab-side form of PACKAGED/LANDED.

One key per line. Other lines are not read.

```
toolchain: <name and dotted version, e.g. 6.0.3>
command: <the command that produced the run>
result: ALL_CHECKS_PASS n=<int>
file: <sha256> <path in return> -> <path in product tree> [base=<sha256>]
basefile: <sha256> <path in return>
```

- `toolchain:` carries a **dotted version**. `swiftc` alone fails the gate; the version is the fact, not the name.
- `command:` is what produced the run, not what would produce it.
- `result:` must be **this return's own run**, written exactly `ALL_CHECKS_PASS n=<int>`. `inherited ops green n=8` is refused: it is someone else's number.
- `file:` says this return file is the new content of that product path. `base=` is the product file's previous sha256 and only has to agree when a `basefile:` line also describes the same return file.
- `basefile:` says this file is carried and hashed but **not** copied into the product: a base export, or the return's own test file.

Rules that come with it:

- The sha256 lines describe **the files in this directory**, not files elsewhere. A file edited after hashing fails.
- A run that did not happen is written `NOT_RUN` in the notes with the reason. It never borrows a number.
- A field the desk cannot fill is left unfilled and named in `NOTES.md`. The gate then refuses, and that refusal is the true state.
