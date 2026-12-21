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
2. `true` means the command was applied - it does not mean the value changed on every call. A command that returns true has run
   its effect; a command that cannot run does not return true. `false` keeps its one meaning: an unknown name (`:124`).
3. The documented defaults keep returning true when they apply (`:113` 0.5, `:114` 0.1), and `photon-sharp-toggle` (`:108`) still
   needs no value. Temporal mode is its own property: the setter that changes it runs the same `update(now)` its siblings run
   (`:123` before `:126`), and that update adds no key to and removes no key from the 19 keys of `parameters` (`:130-141`).

## What it must not break

The two documented defaults stay exactly as they are; `false` is returned for an unknown name and for nothing else; every clamp
bound and every field stays; `parameters` keeps its 19 keys and their meanings, and no new key is added, before and after any command; a bad value - NaN or
infinite - still throws `invalidValue` before any state moves (`:106`); and `command` still validates the time first (`:105`).

Acceptance is measurable in three parts: a known command that needs a value, sent without one, throws `missingValue` and leaves
`parameters` byte-identical, for `photon-sharp-amount` and for each command that guards a value today; `true` is returned exactly
when the command applied - every applying command answers true, an unknown name answers false and touches nothing, and
`photon-sharp-fine-coarse` and `photon-sharp-noise-gate` sent with no value still apply 0.5 and 0.1 and answer true; and
`photon-sharp-set-temporal-mode` with a value applies its own property, runs the same update as its siblings, and leaves
`parameters` with exactly its 19 keys, and no twentieth invented, before and after.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `85b69cc6`, the acceptance tests named above, and one LEDGER row.
