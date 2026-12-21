# implement-command-refusal-truth

Project: gorav. Kind: change.
Base: gorav 85b69cc6

The ask, from the desk's own read of gorav main `85b69cc6` (04:00 +0300), in the shader/bake family: `command` documents its own
contract at `:102-103` - "Returns false only for unknown messages. Bad/unsupported values throw, so a host may retain the
existing visible refusal instead of no-oping" - and the body does not keep it. A known command that carries no value returns
**true**: `:111` runs its assignment only `if let value`, and `:112` and `:117-122` `guard let value else{return true}`. The one
answer a host reads as "applied" is therefore returned for a message that changed nothing. `:123` goes further: it returns true
before `:126`'s `update(now)`, which every other setter runs.

| what | value |
| --- | --- |
| the promise | `:102-103` "Bad/unsupported values throw" |
| a missing value returns true | `:112`, `:117`, `:118`, `:119`, `:120`, `:121`, `:122` |
| a missing value skips the work | `:111` `if let value { factor=clamp(value,0.05,128) }` |
| a setter that skips the update | `:123` `temporalMode=value != 0 ? 1:0;return true` |
| the update every other setter runs | `:126` `update(now);return true` |
| the documented defaults | `:113` `value ?? 0.5`, `:114` `value ?? 0.1` |
| the one false answer | `:124` `default:return false` |

The scan scope, named: this one file, `PhotonSharpRuntime.swift`, 142 lines at `85b69cc6`. The desk searched the `command`
switch (`:104-127`) for a missing-value path (9 hits: `:111-123`) and for a setter that returns before `update` (1: `:123`).
Nothing outside this file was searched; the host that sends these messages is NOT_RUN on this side.

## What the change must do

1. A message that names a known command and carries no value where the command needs one is a refusal: it throws a typed
   `missingValue` and leaves the state untouched. That covers `photon-sharp-amount` (`:111`) and every command that guards a
   value today (`:112`, `:117-122`).
2. `false` keeps its one meaning: only an unknown name answers false (`:124`), and a command that returns true has changed the
   state it names.
3. A setter that returns true runs the same `update(now)` its siblings run: `photon-sharp-set-temporal-mode` (`:123`) stops
   returning before `:126`.

## What it must not break

The two documented defaults stay: `photon-sharp-fine-coarse` with no value still applies 0.5 and `photon-sharp-noise-gate` with
no value still applies 0.1, both returning true (`:113`, `:114`). `photon-sharp-toggle` (`:108`) still needs no value. An
unknown name still returns false and touches nothing. Every clamp bound and every field stays as it is, `parameters` (`:130-141`)
keeps its 20 keys, and a bad value - NaN or infinite - still throws `invalidValue` before any state moves (`:106`).

Acceptance is measurable in three parts: a known command that needs a value, sent without one, throws `missingValue` and leaves
`parameters` byte-identical, for `photon-sharp-amount` and for each command that guards a value today; `false` is returned only
for an unknown name, while `photon-sharp-fine-coarse` and `photon-sharp-noise-gate` sent with no value still apply their
documented defaults and return true; and `photon-sharp-set-temporal-mode` with a value runs the same update its siblings run, so
the parameters it changes are visible in the same call.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `85b69cc6`, the acceptance tests named above, and one LEDGER row.
