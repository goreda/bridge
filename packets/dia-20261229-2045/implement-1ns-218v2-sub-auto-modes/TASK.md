# implement-1ns-218v2 - sub-auto modes (no/exact/fuzzy/all) against a base that ships its bytes

Block dia-20261229-2045. Module: GorAVSubtitles. Size M1. Source: `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` in the gor delivery tree (product root
`archive/gor/Packages/gorav` inside the gor delivery branch - the file's own location, corrected 2026-12-29) at commit `5b343a3e8`, sha256 `916511c7a6386df47030b9840481986bd523365294ac0c37bdc20c99d410c924`,
171 lines. The bytes themselves do not travel in this packet: the bridge is public and product source does not go
into it. They reach the lab by a private channel, and `files/measured-at.txt` carries the digest and the counts so
the lab can verify what it was handed against what this card names.

**This is the re-cut of 1ns-218**, which was closed as dead on arrival on 2026-12-29: it named its base export and
shipped no bytes, and the commit it named as its source was the decoder-only candidate tree, not gorav main. This
version names the gor delivery tree, and the bytes it is a change against do not travel in this packet:
they reach the lab on the private channel, and `files/measured-at.txt` carries the digest so the lab can check what
it was handed against what this card names.

Base: goreda/gorav 5b343a3e8
base: goreda/gorav 5b343a3e8
step: read Sources/GorAVSubtitles/SubtitleAutoLoad.swift at that base - it carries no `SubtitleAutoLoadMode` and no
      `discover(forVideoPath:searchPaths:mode:)` overload, so every call behaves as exact
step: a reader holding the base tree can confirm the absence with `grep -n "mode" <that file>`; the digest in
      files/measured-at.txt says which bytes that answer is about
step: mpv v0.41.0 documents four `--sub-auto` modes - no, exact, fuzzy and all - which anyone holding mpv's own
      documentation can check; the base file names none of them
file: Sources/GorAVSubtitles/SubtitleAutoLoad.swift
station: GorAVSubtitles
new file: none - this card changes an existing file

**The full identity of that revision is not in this packet and is not lost:** it is on the private channel, in `BASE.txt` inside the base archive the lab received and confirmed at 21:11:56. This packet names the revision by seven characters and proves the bytes by sha256, which is what a public surface carries.

**Base, said once so nobody re-derives it:** this card names base `5b343a3e8` (gor delivery tree, product root
`archive/gor/Packages/gorav`) and the file `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` at it, sha256
`916511c7a6386df47030b9840481986bd523365294ac0c37bdc20c99d410c924`, 171 lines, 8300 B. The packet does NOT carry those
bytes: this repository is public and product source does not go into it. The digests match the base tree, and the
bytes reach the lab on the private channel; `files/measured-at.txt` is what the lab checks its copy against.

## What to build

1. Add `public enum SubtitleAutoLoadMode: String, Sendable { case no, exact, fuzzy, all }` with the four names exactly as
   quoted in the mpv v0.41.0 `--sub-auto` text, and `discover(forVideoPath:searchPaths:mode:)`.
2. Keep the existing entry points working: `discover(forVideoPath:)` and `discover(forVideoPath:searchPaths:)` mean
   `.exact`, so no caller changes.
3. `.no` returns an empty result as a fact, not an error. `.fuzzy` accepts a subtitle whose basename contains the video
   basename. `.all` returns every subtitle in the video's own directory and in the configured search paths.
4. Ordering extends the order this file already implements: exact basename first, then tagged matches, then fuzzy matches,
   then the remaining files, each band sorted by path and not by tag; dedupe by path. The existing symlink and
   special-file handling is untouched.
5. Nothing in this card invents a directory name: the directories are this file's own configured search paths and the
   caller's `searchPaths`.

## Done means

- Ten checks added to the existing `subtitle-autoload-tests` coverage: mode no returns empty; exact finds
  `movie.en.srt`; fuzzy finds `movie.2024.en.srt`; fuzzy does not match an unrelated name; all returns every subtitle in
  the directory and in the search paths; ordering is exactly the order above with a fixture whose listing order is
  reversed AND whose two tagged matches sort differently by tag and by path - `movie.a-b.srt` before `movie.a.srt` by
  path and after it by tag - because a fixture with only one order cannot tell a correct sort from the wrong one; a
  symlink loop is still skipped.
- Three more, because the definitions below are stronger than the first seven and a green run has to test what they
  say, not something weaker that happens to pass:
  - `.fuzzy` matches a case-sensitive literal substring: `MY_movie.srt` matches `movie.mp4`, `MY_MOVIE.srt` does not,
    and the suffix is kept as one tag. A second assert in the same check, on `movie.2024.EN.srt` against `movie.mp4`: the tag is
    `2024.EN` as written, not reconstructed, and the tag's own casing is preserved - so that
    assert can fail, and it is not the case-varied match.
  - the superset property: a file matched only by `fuzzy` is also returned by `all`, in the same run, asserted on both
    result sets. A run where `all` drops a fuzzy result and adds an unrelated one must fail here.
  - the pair: a readable directory with no sidecars is `.listed([])` and an unreadable one is `.refused` - two asserts,
    one check - because a card that says the two outcomes are never collapsed and tests neither has said nothing.
    The `.refused` arm needs a non-root user: root reads a mode-000 directory, so under root that arm is written
    NOT_RUN with that reason and never counted as passed.
- The checks that were already in that target still pass unchanged, and the `vtt` extension case still passes. The return
  states that both were re-run.
- Run: `swift run subtitle-autoload-tests`. Paste the command, the PASS/FAIL counts and the exit code.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the
reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda
integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command
with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file
of the return.

Return the whole changed file, the whole test file, the base you started from (its bytes reach the lab on the private channel; its digest is in `files/measured-at.txt`), and a README that
names the run command and its output. Nothing else.

Mechanical fields, so the gates read the packet's own statement rather than inferring it:

integrator: goreda
toolchain: Linux Swift 6.0.3, no macOS run on the lab side
target tree: goreda/gorav
target file: Sources/GorAVSubtitles/SubtitleAutoLoad.swift
delivers: the lab's return - the whole changed `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` at base `5b343a3e8` (sha256 `916511c7a6386df47030b9840481986bd523365294ac0c37bdc20c99d410c924`, 171 lines, 8300 B) with the test file carrying the ten mode checks and a README naming the run command; goreda applies it on the gorav lane, because the file's own location is that tree
result line: the return states `rc=<int>` and `ALL_CHECKS_PASS n=<int>` on their own lines, beside the command and the
PASS/FAIL counts, so the result is a measurement and not a sentence
runnable=no reason=the card's measurement is the lab's `swift run subtitle-autoload-tests` on Linux Swift 6.0.3 over the files the return carries; this packet ships no code to run, and the base bytes the change is against are not in this repository, so a run here would measure the absence of the change and nothing about the change itself
## What the two looser modes mean

`fuzzy` matches a subtitle whose name CONTAINS the media filename, and the comparison is case-sensitive. The manual
is silent on case; mpv's source at v0.41.0 is not - `external_files.c` to `bstr_find` to `bstr_startswith` to
`memcmp`, no folding. So `MY_movie.srt` matches `movie.mp4` and `MY_MOVIE.srt` does not, and we follow the source
because this card exists for mpv parity.

The tag's shape does not change: it remains the entire remainder after the video's basename and a dot, as one token,
which is what the code does today. Fuzzy loosens the matching, not the tag.

Which check guards which property, because the matching axis changed twice tonight: the pair in C3 below separates a
case-sensitive substring match from a case-insensitive whole-word one - `MY_movie.srt` is a substring match and not a
whole-word one - so a green C3 is what says the definition above is the one implemented.

`all` is a strict superset of `fuzzy`: the same results plus otherwise-unmatched subtitle files in the searched
directories. It is not an independent mode; if `all` dropped the fuzzy results, its name would mislead.

Required and unchanged, stated as constraints rather than history: exact-basename results first and tagged after,
ordering deterministic by path; `ssa` normalises to `ass`; the extension whitelist stays srt, vtt, ass and ssa and an
unknown extension never returns; an empty list and an unreadable directory remain different outcomes and are never
collapsed; a candidate's identity is the discovered path, not a resolved link target.

One line of source truth for the return: the header comment in the file this card names, which says tagged matches
are sorted by tag, is wrong and is being corrected to sorted by path. The code is right. This is a comment fix and
moves no behaviour.

Done means the lab runs `swift run subtitle-autoload-tests` on Linux Swift 6.0.3 and returns the command, the PASS/FAIL counts and the exit code over the ten mode checks this card adds and the checks already in that target.
