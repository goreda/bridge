# 1ns-glyphs-key-probe-01 - is the key the engine rejects a key the format itself defines?

Synthetic and public only. The packet carries documents written for this card. No product source, no
user font files (a `.glyphs` file from a working disk is someone's design work and does not go on a
public repo), no credentials, no personal data.

## The claim this card is about

Stated by the desk, measured on the KNI side on 2026-12-19, and **not re-measured here**:

- the engine cannot open a `.glyphs` file that Glyphs itself saved;
- it stops at the font header with `unsupported: key stems in font`;
- a scan of the corpus on the KNI side reports 2,757 `.glyphs` files and zero application records.

That measurement was made with the KNI architecture's own code, so it may be the engine agreeing with
itself. This card asks for the same claim to be established from outside.

## What this packet establishes, and what it does not

Establishes: what a `.glyphs` document carries at the font header, read by a parser written for this
card; whether the key the engine names is present in it; and whether that key is one the format's own
specification defines. That last part is the finding. A key the format defines and the engine refuses is
"known but unsupported", which is a different and heavier thing than an unknown key.

Does not establish: that the engine rejects this file (no KNI code was run, and none is in this packet),
that the corpus count is right, or that any particular real Glyphs file behaves the same way.

## The format, and the one line that matters

The format is the OpenStep ASCII property list described by the Glyphs file format specification,
version 3:

    https://github.com/schriftgestalt/GlyphsSDK/blob/Glyphs3/GlyphsFileFormat/GlyphsFileFormatv3.md

Under the section `Document`, among the font header keys, the specification defines:

    stems: array = []   The stems of the font.

So `stems` is a documented document-level key. Read that line in the specification yourself before you
accept anything else in this packet.

## The documents

All five are written by the desk for this card, to the specification above. None was saved by Glyphs and
none was produced by KNI.

| file | bytes | sha256 |
|---|---|---|
| `fixtures/external-v3.glyphs` | 614 | `97f74eac9ae709497e54d771b0081e08e601c574fb5e0cb166d1342663223d03` |
| `fixtures/control-v3-nostems.glyphs` | 532 | `5e17219ec26a06245229243846bd4f757456954a9aea789a86f3bdd84fec4579` |
| `fixtures/undocumented-key-v3.glyphs` | 548 | `15b22e704ce915fdc428f65845ffa2bbdef5104700b5054ebff9de3093759ab4` |
| `fixtures/unsorted-v3.glyphs` | 614 | `4c1816e95e8458694cf566f7bea6b91a35df8f4e536d70ed4ff8c4a4b030a2ff` |
| `fixtures/broken-v3.glyphs` | 613 | `42cfbffab7e80415d386243ee62374921ea014cdd80336ad85520b4a4df7c757` |

`external-v3.glyphs` is the document under test: a version 3 document with one master, two glyphs, and a
document-level `stems` array. `control-v3-nostems.glyphs` is the same document with the `stems` block
removed and nothing else changed. The control is what makes the verdict discriminating rather than a
foregone conclusion.

The fixture is the desk's construction. If the real format differs from what is written here, the desk's
fixture is the defect, and saying so is a result, not a complaint.

## The tool

`glyphs_probe.py` parses the document with its own OpenStep property-list reader. Standard library only,
imports `ast`, `os`, `sys`, and the runner checks that list, so the reading shares no code with the
engine and with KNI. It prints the font-level keys in file order, checks that they are in the
alphabetical order the specification requires, and answers the question.

Verdict rule, stated so you can disagree with it:

- `rejected key=<k> at=font-header spec=documented` when the document carries `stems`;
- `rejected key=<k> at=font-header spec=undocumented` when `stems` is absent but the document carries a
  font-level key the specification does not define;
- `opens` when every font-level key is one the specification defines and none of them is `stems`;
- `parse-failed line=<n>` when the document is not a valid document at all.

The key is always named. A different key than `stems` is not a contradiction of the desk's claim, it is
a heavier finding, and this card wants it named.

## Run it

    sh run.sh

Expected on the packet as shipped:

```
IMPORTS ast os sys
SELFTEST_OK n=10
DOCUMENT file=external-v3.glyphs bytes=614
PARSE ok
FORMAT version=3
ORDER alphabetical yes keys=9
KEYS .appVersion .formatVersion familyName fontMaster glyphs stems unitsPerEm versionMajor versionMinor
DOCUMENT_KEYS present=familyName fontMaster glyphs unitsPerEm
STEMS present index=5 of=9
BEFORE_STEMS .appVersion .formatVersion familyName fontMaster glyphs
UNDOCUMENTED none
SPEC key=stems documented=yes section=Document
VERDICT rejected key=stems at=font-header spec=documented
DOCUMENT file=control-v3-nostems.glyphs bytes=532
PARSE ok
FORMAT version=3
ORDER alphabetical yes keys=8
KEYS .appVersion .formatVersion familyName fontMaster glyphs unitsPerEm versionMajor versionMinor
DOCUMENT_KEYS present=familyName fontMaster glyphs unitsPerEm
STEMS absent
BEFORE_STEMS .appVersion .formatVersion familyName fontMaster glyphs
UNDOCUMENTED none
VERDICT opens
```

The exit code is 0. `BEFORE_STEMS` is there because the engine stops at `stems`: everything listed on
that line is a key it had already accepted before it stopped.

## The red arms, measured before the cut

1. `control-v3-nostems.glyphs`: remove the `stems` block and the verdict flips to `opens`. The verdict
   follows the key, not the file.
2. `unsorted-v3.glyphs`: `familyName` moved after the `fontMaster` block. `ORDER alphabetical no`, and
   the self-check refuses the case. The order check can fail.
3. `undocumented-key-v3.glyphs`: an invented font-level key `zzProbeKey`. `UNDOCUMENTED zzProbeKey` and
   `VERDICT rejected key=zzProbeKey at=font-header spec=undocumented`. The two weights are told apart.
4. `broken-v3.glyphs`: one `;` removed. `PARSE fail line=71` and exit 1. The parser does not accept
   everything it is given.

## What we want back

One line, naming the file you used and the key you found:

    VERDICT <opens | rejected key=...> file=<name> sha256=<...> spec=<documented|undocumented>

plus, if your reading of the specification differs from the desk's, that difference in one line. Do not
add KNI code to this packet: the point is a reader that shares nothing with the engine.

## Boundary

No repository or account access is given or needed. Everything is in this packet on the public bridge.
One command, one output, Linux, Python 3 standard library.
