# Where the donor vendor bytes live - the owner's decision, nothing started

Status: open. Nothing in this file is chosen, ordered, bought or started. It exists so the owner can answer one
question in his own words: where a copy of the vendor tree lives off his Mac.

## 1. Why the question exists

The owner's requirement (2026-12-15 22:37): if something happens to this computer, development must continue on
another one. The repo can carry code, scripts and manifests. It cannot carry the vendor tree: eight pieces
(mpv, the ffmpeg pair, node, yt-dlp, chromium, gifsicle, mus2, whisper-live and its models) live only in
`Resources/vendor` on his machine today, and four of them have no public source at all: `mus2` (built from
`mus2.py`), `whisper-live` (built here with cmake), the four whisper model files, and the patched
`webtorrent-cli` subset.

So a second machine needs a donor copy of those bytes. That copy is storage, and storage is an account and a
bill, which makes it the owner's decision by the project's gate rule. This file states the options and their
cost; it does not pick one.

## 2. How much has to be stored

An estimate, because no tree this lane can reach holds the owner's vendor bytes:

| Piece | Rough size |
| --- | --- |
| whisper models: large-v3, medium, small, tiny, plus the silero VAD file | about 5.2 GB (large-v3 is about 3.1 GB of it) |
| whisper-live binary and its libwhisper/libggml dylibs | about 100 MB |
| chromium headless shell | about 150 MB |
| mpv plus its dylibs | about 90 MB |
| the ffmpeg pair and its dylibs | about 120 MB |
| node | about 50 MB |
| mus2, webtorrent-cli, wt_server, magnet_search, mega_relay, gifsicle | about 40 MB |
| **total** | **about 5.8 GB, call it 6 GB** |

The measured number comes from his Mac in one command, once he is willing to run it:

```
du -sh ~/Downloads/gor/Resources/vendor
```

The models are optional rows in the manifest, so a donor without them is about 600 MB and costs about a tenth
of the figures below.

## 3. The options, in plain words

Prices checked on 2026-12-16 at the sources named. They are list prices in US dollars, for about 6 GB stored,
and none of them includes anything this project has already bought.

**A. A new private bucket in the Backblaze B2 account he already has.** He already holds a B2 account (the
vault names it, and one bucket is in use for middots audio), so this adds a bucket, not a company. About
$6.95 per TB per month, which is about $0.04 a month for 6 GB; downloading it back is free up to three times
what is stored. Source: https://www.backblaze.com/cloud-storage/pricing
What it does not protect against: he still has to keep the account's sign-in, and the bytes are only as good as
the last upload.

**B. A new private bucket in Cloudflare R2.** He already has a Cloudflare account. About $0.0185 per GB per
month for standard storage, so about $0.11 a month for 6 GB, and no charge for downloading. Source:
https://developers.cloudflare.com/r2/pricing/
What it does not protect against: the same account question as A, and R2's price is in the middle of a change
from $0.015 to $0.0185 per GB per month, so the figure should be re-read when it is actually used.

**C. Release assets on the private `goreda/instinct` repo.** No separate account and no separate bill: the
repo already exists and is private. GitHub's own documentation recommends releases rather than the repository
itself for large binaries, and it blocks any single file over 100 MiB inside the repository. Source:
https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github
What it does not protect against: the bytes live in the same account as the code, so losing the GitHub account
loses both; and the per-file size limit has to be checked against the largest model before this is relied on.
The 3.1 GB large-v3 file may not fit this option at all.

**D. His Mac only.** No cost. This is today's state, and it fails the requirement he stated: a second machine
would have no vendor tree to provision from.

## 4. What is not decided here

- No bucket, repo, account or upload is created by this file or by this patch.
- No credential, key or account detail is recorded in the tree. A key belongs in the vault, and the repo only
  ever names the storage, never its secret.
- The `install_source` column in `architecture/vendor-manifest.tsv` stays `unknown` for these rows until the
  storage exists. `tools/vendor-provision.py --from <donor>` works today with a local copy of
  `Resources/vendor` and needs no account at all, which is what the clean-machine drill in
  BUILD_AND_INSTALL.md section 8 uses.

## 5. The one question for the owner

Which of A, B, C or D, and if it is A or B, is a new bucket in the account he already has acceptable, or does
he want a separate one? The answer decides the `install_source` values, and nothing else in this card moves
before it.
