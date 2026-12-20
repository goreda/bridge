# s2-engine-declared

Project: gor. Kind: rule.

One claim: the fix for the Engine/S2 contradiction is a rule, not a patch, and the rule can be chosen against a number. On
the newer tree S2 fires 23 times on 20 files; 15 of those findings sit on files whose own header declares an engine, and 8
sit on files with no readable header at all. Each candidate rule below was run against that population in this packet.

## The options, and what each does here

| option | rule | findings left |
| --- | --- | --- |
| A | exempt per declared engine: `gorav_import` needs `Engine: gorav|both`, `mpv_reference` needs `Engine: mpv|both` | 8 |
| B | exempt on any declaration: `Engine: mpv|gorav|both` exempts both rules | 8 |
| C | fire only when the header declares `Engine: none` | 0 from S2; no file declares `none` |
| D | keep S2, and make a declaration that disagrees with the code a header failure | 12 files move from S2 to the header rule |

A and B are indistinguishable on this tree: no file declares one engine and then uses the other in code, so the per-engine
version costs nothing extra. C empties the rule entirely, because nothing declares `none` - which is the same as saying the
field is not being used to say "I do not touch the engine", so a rule keyed on it would be keyed on a value nobody writes.

## The constraint that holds whatever is chosen

Every survivor of A and B is one of the 8 files with no readable header. A rule keyed on a declaration cannot evaluate a
file that has none, so an exemption of this shape silently clears files it could not read - unless the rule says out loud
that an unreadable declaration is not an exemption. That is the one line any of these options needs, and it is the reason
the 8 matter more than the 15.

## Recommendation, and its ground

A, with the explicit clause that a file whose `Engine:` line cannot be read gets no exemption and is reported under the
header rule. It keeps the rule's meaning (the declaration is the file's statement about itself), it clears the 15 findings
that are the declaration being punished, and it leaves the 8 visible instead of silent. D is the alternative if the product
would rather have the field enforced than exempted; it moves the same 12 files from one rule to the other and changes
nothing about the 8.

This card does not decide it. It states the options, the numbers, and the one clause none of them can skip.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
