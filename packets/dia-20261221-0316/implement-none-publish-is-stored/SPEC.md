# implement-none-publish-is-stored

Project: gorav. Kind: change.
Base: gorav 4b651d8d

The ask, from the `none-means-two-things` return (20 Dec, 841 / 218): `read` at `:111` answers `values[property] ?? .none`, so a
property that was never published and one published as `.none` read the same, and the doc at `:107` states that conflation as
the contract. The publish path makes it worse: `:121` defaults the old value to `.none`, so the FIRST publish of `.none` is
equal to that default, takes the early return at `:122-126`, counts a dedup skip, and never reaches the store write at `:127`.
A property published as `.none` therefore stays absent from the store and notifies nobody, while a later concrete-to-none
publish is stored. The lab's words: a single read or one emitted `old` cannot separate the two facts, a caller holding history
might; the tally is one-file scope.

| what | value |
| --- | --- |
| the read that conflates | `:111` `return values[property] ?? .none` |
| the doc that states it | `:107` `/// Current value; \`.none\` when the property was never published.` |
| the default that hides a first publish | `:121` `let old = values[property] ?? .none` |
| the early return | `:122-126` `guard old != value else { counters.dedupSkips += 1 ... return false }` |
| the store write it skips | `:127` `values[property] = value` |
| the store's start | `:100` `private var values: [ObservationProperty: ObservationValue] = [:]` |
| value cases | `:13-18`, 6 cases, `.none` first |

The scan scope, named: this one file, `ObservationSurface.swift`, 163 lines at `4b651d8d`. The desk searched it for `values[`
(3 hits: declaration `:100`, read `:111`, publish `:121`, write `:127`), for the word `unpublished` (0 hits), and counted the
`ObservationValue` cases (6). Nothing outside this file was searched; the publishers and readers live in
`GorAVEmbeddedSession`, which is NOT_RUN on this side.

## What the change must do

1. A property that has never been published is distinguishable from one published as `.none`: the read path returns a case
   for "never published" instead of borrowing `.none`, and `ObservationValue.none` keeps its mpv meaning (unavailable).
2. The first publish of any value, `.none` included, reaches the store at `:127`, counts as a change and notifies the
   observers registered for that property, with the change's `old` naming the never-published state rather than a value.
3. A repeat publish of a value equal to the stored one stays a dedup skip: `counters.dedupSkips` moves, `changed` does not,
   nobody is notified, and the call returns false.

## What it must not break

`ObservationValue`'s six cases and `ObservationProperty`'s 20 raw values (`:24-45`) stay as they are; `ObservationChange`
keeps its `property`/`old`/`new` shape (`:47-57`); the counters keep their four fields and their meaning (`:88-97`); the lock
discipline is unchanged - one `NSLock` held across the store read and write, handlers called after it is released (`:132-134`);
`observe` still replays nothing (`:139-141`); and a concrete-to-none transition still stores, counts and notifies.

Acceptance is measurable in three parts: on a fresh surface, a property read before any publish reports never-published while
the same property after `publish(.none)` reports published-none, and a second equal publish is a dedup skip; `counters` read
`publishes`=2, `changed`=1, `dedupSkips`=1 after those two calls, and one observer registered before the first publish is
called exactly once; and the six `ObservationValue` cases and 20 property raw values are byte-identical to today's.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `4b651d8d`, the acceptance tests named above, and one LEDGER row.
