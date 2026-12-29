# implement-1ns-218v2 - sub-auto modes (no/exact/fuzzy/all) against a base whose bytes are not in this packet

Block dia-20261229-2045. Module: GorAVSubtitles. Size M1. Source: `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` in the gor delivery tree (product root
`archive/gor/Packages/gorav` inside the gor delivery branch - the file's own location, corrected 2026-12-29) at commit `5b343a3e8`, sha256 `916511c7a6386df47030b9840481986bd523365294ac0c37bdc20c99d410c924`,
171 lines. The bytes themselves do not travel in this packet: the bridge is public and product source does not go
into it. They reach the lab by a private channel, and `files/measured-at.txt` carries the digest and the counts so
the lab can verify what it was handed against what this card names.

**This is the re-cut of 1ns-218**, which was closed as dead on arrival on 2026-12-29: it named its base export and
shipped no bytes, and the commit it named as its source was the decoder-only candidate tree, not gorav main. This
version names the gor delivery tree, and the bytes it is a change against are in the packet.

Base: goreda/instinct 5b343a3e8
base: goreda/instinct 5b343a3e8
step: read Sources/GorAVSubtitles/SubtitleAutoLoad.swift at that base - it carries no `SubtitleAutoLoadMode` and no
      `discover(forVideoPath:searchPaths:mode:)` overload, so every call behaves as exact
step: a reader holding the base tree can confirm the absence with `grep -n "mode" <that file>`; the digest in
      files/measured-at.txt says which bytes that answer is about
step: the quoted mpv v0.41.0 text in MPV-QUOTE.txt names four modes; the file names none of them
file: Sources/GorAVSubtitles/SubtitleAutoLoad.swift
station: GorAVSubtitles
new file: none - this card changes an existing file

**Two different facts, two different names.** The commit resolves in `goreda/instinct`, where the gor delivery
tree is vendored at `archive/gor`; the tree the return lands in is `goreda/gorav`. The `Base:` line names the
repository the commit actually resolves in, and the `target tree:` field below names the landing tree. Corrected
2026-12-29 after the 1ns seat read this card five times past a base line that attributed the commit to the
landing tree.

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
3. `.no` returns an empty result as a fact, not an error. `.fuzzy` accepts a subtitle whose name CONTAINS the video filename, case-sensitive (`memcmp`, see layer 1). `.all` returns every subtitle in the video's own directory and in the configured search paths.
4. Ordering extends the order this file already implements: exact basename first, then tagged matches, then fuzzy matches,
   then the remaining files, each band sorted by path and not by tag; dedupe by path. The existing symlink and
   special-file handling is untouched.
5. Nothing in this card invents a directory name: the directories are this file's own configured search paths and the
   caller's `searchPaths`.

## Done means

- Seven checks added to the existing `subtitle-autoload-tests` coverage: mode no returns empty; exact finds
  `movie.en.srt`; fuzzy finds `movie.2024.en.srt`; fuzzy does not match an unrelated name; all returns every subtitle in
  the directory and in the search paths; ordering is exactly the order above with a fixture whose listing order is
  reversed AND whose two tagged matches sort one way by path and the other by tag (`movie.a-b.srt` before
  `movie.a.srt` by path, after it by tag), because a fixture with a single order cannot tell a correct sort from the
  wrong one; a symlink loop is still skipped.
- Three checks that test the behaviour rather than this card's invention: the case-sensitive pair - `MY_movie.srt`
  matches `movie.mp4` and `MY_MOVIE.srt` does not, with the suffix kept as one tag, and `movie.2024.EN.srt`'s tag is
  `2024.EN` as written, so the tag's own casing is preserved and that assert can fail; a fuzzy result that `all` must
  also return, in the same run and asserted on both result sets (so `all` is a superset by measurement, not by
  assertion); and the `.listed([])` versus `.refused` pair, where empty is a fact, unreadable is a refusal, and the two
  are never collapsed.
  The `.refused` arm requires a non-root user. When the lab runs as root, root can read the unreadable directory, so
  the arm is NOT_RUN with that reason and is never counted as passed.
- The checks that were already in that target still pass unchanged, and the `vtt` extension case still passes. The return
  states that both were re-run.
- Run: `swift run subtitle-autoload-tests`. Paste the command, the PASS/FAIL counts and the exit code.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the
reason, never as passed.

Base evidence, measured by two independent rigs on Swift 6.0.3, x86-64 Linux, and stated no wider than it was measured: the
`GorAVCore`, `GorAVSubtitles` and `GorAVFFmpegAdapter` targets each build, and `source-plan-tests` builds and runs 9/9. The root
package graph is macOS-bound - a root build reaches `GorAVEmbeddedShell/EmbeddedSessionSeam.swift` and stops on `no such module
'AppKit'` - so this card does not claim, and must not be read as claiming, that the tree compiles at its base. No Linux run will
produce a root green, and none is asked for here.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda
integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command
with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file
of the return.

Return the whole changed file, the whole test file, the base you started from (it is NOT in this packet; its digest and counts are in `files/measured-at.txt`), and a README that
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
## Layer 1 - what mpv does

Quoted from `MPV-QUOTE.txt` in this packet (mpv v0.41.0, `DOCS/man/options.rst`, tag `v0.41.0`, fetched 2026-12-10, the
file carries its own source tag and digest):

    :exact: Load the media filename with subtitle file extension and possibly language suffixes (default).
    :fuzzy: Load all subs containing the media filename.
    :all:   Load all subs in the current and --sub-file-paths directories.

Two things the manual does not say, and the source settles: mpv's containment is a plain substring search
(`bstr_find` reaching `bstr_startswith`, which uses `memcmp`), so it is CASE-SENSITIVE. `MY_movie.srt` matches
`movie.mp4`; `MY_MOVIE.srt` does not. This card follows the source, because the card exists to match mpv. A later
request for case-insensitive matching is a named divergence from mpv, not a reading of it.

## Layer 2 - what this file does today

Measured against the base this card names: exact-basename matches first, then tagged matches where the tag is the
entire remainder after `basename.` as one token, both ordered deterministically by path; `ssa` normalises to `ass`;
the extension whitelist is srt, vtt, ass and ssa and an unknown extension never returns; an empty list and an
unreadable directory stay different outcomes and are never collapsed; a candidate's identity is the discovered path,
not a resolved link target. There is no mode dimension: every call behaves as exact.

## Layer 3 - where the four modes land

| mode | mpv's words | this card | divergence |
| --- | --- | --- | --- |
| `no` | not a subtitle mode in the quote; mpv treats `no` as "no automatic loading" | returns an empty result as a fact, not an error | none in effect |
| `exact` | the media filename with subtitle extension and possibly language suffixes | today's behaviour, unchanged, and what the two existing entry points mean | none |
| `fuzzy` | every sub whose name CONTAINS the media filename, case-sensitive | the same containment, case-sensitive, per the source | none on the matching rule; ordering is ours |
| `all` | every sub in the current and configured directories | every sub in the video's directory and the configured search paths, including everything `fuzzy` returned | mpv does not say `all` is a superset of `fuzzy`; we make it one on purpose, so `all` never drops a `fuzzy` result |

One line of source truth for the return: the header comment in the file this card names, which says tagged matches
are sorted by tag, is wrong and is being corrected to sorted by path. The code is right. This is a comment fix and
moves no behaviour.

Done means the lab runs `swift run subtitle-autoload-tests` on Linux Swift 6.0.3 and returns the command, the PASS/FAIL counts and the exit code over the ten mode checks this card adds and the checks already in that target.
