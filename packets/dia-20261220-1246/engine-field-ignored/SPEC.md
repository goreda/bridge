# engine-field-ignored

Project: gor. Kind: measure.

One claim: the gate requires an `Engine:` declaration on the fourth header line, parses its value, and never reads it. The
value is used for one thing only - whether the header is well formed. The S2 rule, in the same gate, says that only Engine
talks to an engine and fires on any mpv identifier or GorAV import outside `Sources/gor/Engine/`. On the newer tree S2 fires
23 times across 20 files, and 12 of those files declare `Engine: both` or `Engine: gorav` in their own header. The rule that
reads the declaration and the rule that polices the behavior never meet.

## What S2 is made of

23 findings on 20 files, two different rules:

| rule | findings | files |
| --- | --- | --- |
| GorAV import outside Engine | 13 | 10 files |
| mpv reference outside Engine | 10 | 7 files |
| both on the same file | - | 3 files |

The identifiers it matches are `MPVClient`, `MPVCommand`, `mpv_core` and `ipcCommand`, searched in stripped code, so a hit is
a real code reference and not prose.

## What those files say about themselves

| `Engine:` line | files |
| --- | --- |
| `both` | 10 |
| `gorav` | 2 |
| no readable 4-line header | 8 |

`Sources/gor/Playback/MPV.swift` is the largest single case: it declares `Engine: both` and carries 85 mpv identifiers. That
is not a hidden violation - the file says what it does, the gate reads the sentence, requires it to be well formed, and then
flags the file for doing it.

## The line that makes this a defect rather than a policy question

In the gate, `m4` appears three times: the match on line 4, the header-form test that ORs it with the other three lines, and
nowhere else. There is no comparison of the declared engine against the station, the imports, or the S2 finding. A field that
must be filled in, is never read, and contradicts another rule of the same gate is a field the gate is teaching people to
write and ignore.

## Scope, stated

This card does not decide whether `Sources/gor/App` and `Sources/gor/Playback` are allowed to talk to mpv - that is the
product's call. It measures that the gate holds both positions at once: the header declares the engine, the rule forbids it,
and nothing joins them. The 8 files with no readable header are the same shape from the other side: their declaration is
missing, so the question cannot even be asked of them.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
