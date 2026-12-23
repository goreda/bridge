# implement-an-outage-is-not-a-missing-flow

Kind: change. This card is the claim and its lines, not the file: the base file travels to the lab over its own
private channel (rule 196). Return: one patch to `service/src/magic-link-routes.mjs` and one LEDGER row.

Base: middots 6db97946cd9b8c7259b32967a625376397b3632c

Integrator: the middots seat. Target tree: goreda/middots main.

**What is being changed.** Read on the snapshot the bridge carries (`snapshots/middots-lane1-6db9794`,
`service/src/magic-link-routes.mjs`, 375 lines, sha256 `0960c1889eaa854a3d4c9b70252dccbcf6964858cccb016e2ccbc7addf8acf1f`):

| line | bytes | what it does |
| --- | --- | --- |
| `:134` | `if (!configured(env)) return reply({error:'email flow unavailable'},503);` | the configuration refusal: this install has no email flow, and a retry does not change that |
| `:216` | `} catch { return reply({error:'email flow unavailable'},503); }` | the answer every route falls into when anything throws, byte-identical to `:134` |
| `:14` | `if (!r.ok) throw new Error('authority unavailable');` | the registry failure the same file already names `authority-unavailable` at `:47` |

So a register, consume or login that fails because the authority cannot be reached answers as a deployment that was
never configured. A caller cannot tell a retry from a dead end, and the answer that says "this install has no email
flow" is produced by an exception rather than by the configuration check. The same catch also takes a fault that is
not the authority failure - a `TypeError` inside a route, for instance - and gives it the configuration answer too,
which is the answer that hides the fault.

## The question this card answers

does a route that fails because the authority is unreachable answer with its own status and its own name, distinct
from a deployment that has no email flow, and does a fault that is not the authority failure keep an answer of its
own instead of the configuration one?

## Acceptance, written one by one

1. a register start whose registry call fails answers 503 with a retry flag set and an error that names the
   authority, not the flow;
2. an unconfigured deployment keeps `email flow unavailable` at 503 and carries no retry flag;
3. consume and login answer the authority failure the way register does - one answer per cause, not one per route;
4. a fault that is not the authority failure answers with its own status and does not read as an unconfigured
   deployment;
5. a test that is red at the base and green after the change.

## What the capture carries

A capture is one `EVIDENCE n=6` line, the `CLAIM` lines `files/claim-fields.txt` names, one
`ROUTE name=<route> answer=<error>` line per route, and one `CHECK name=<name> result=PASS` line per check. Each
error is the answer's text with its spaces written as hyphens, so a value stays one token.

## What this card does not test, and says so

The registry itself is not exercised: the capture measures the answer a route gives when its registry call fails,
not what the registry does. `/auth/receipt`, `/auth/email/start` and the three operator import routes keep their
current answers and are outside this card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key,
connection string or user datum is present. No product source is carried here (rule 196). The derived line is in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `service/src/magic-link-routes.mjs` in the lab's own clone: the catch that ends the routes answers the
authority failure with its own status, its own error and a retry flag; the unconfigured deployment keeps
`email flow unavailable` and gains no retry flag; a fault that is not the authority failure answers with a status of
its own. Nothing else in the file changes.

## Out of scope

`service/src/magic-link-registry.mjs`, which is not on the bridge tree, and the worker that mounts these routes.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
