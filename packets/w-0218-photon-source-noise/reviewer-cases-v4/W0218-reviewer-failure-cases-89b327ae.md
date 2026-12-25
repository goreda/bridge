# W0218 photon noise-feed pilot - in2tinct reviewer failure cases (v4, frozen; written without reading any solver fix)

Status: AUTHORED, not executed against a fix. Derived only from the baseline packet (pin 3e5b0f43...), PROBLEM.md, harness, manifest and fresh-480 evidence. No solver fix or 1nstinct result was read. Software llvmpipe only, no real GPU, no owner-eyes acceptance, no product claim. Delivery id photon123-noise-pilot-v1.

## Findings from the baseline packet itself (executed: read + arithmetic + oracle on fresh-480-events.json)
1. First live feed is at wall 30.81s, not "13.886s". The 13.886s event is has_feed=false (noise=0.1 fallback). The packet's "first feed 13.886s" is a fallback payload.
2. Seek event is at wall 10.02s, but observer.lua schedules seek at 8s after file-loaded. Under llvmpipe the harness clock drifts ~2s. Post-seek deadline must be measured from the seek event, not file-loaded.
3. Only 4 scene-feed events in 30s, 2 with has_feed=true, 22ms apart. That is not per-frame. check_noise_feed.py needs only one live event <=5s and any strength-mult, so it can pass with one stray event.
4. The checker's "first<=5" uses wall since file-loaded for the whole run. A feed at 1s then dead after seek passes.
5. BASELINE-ONLY finding: with the baseline shader excerpt, smooth_noise=0.1 gives factor 1 - smoothstep(.05,.35,.1)*.5 = 0.9630 (about -3.7% grain), while the contract says missing source uses x1.0. This says nothing about a fix. The oracle does not hardcode it; C5 checks the delivered multiplier events instead, or returns UNKNOWN.
6. Missing observability, not a proven algorithm failure: the has_feed=true payload shows no provenance key. Keys seen are only peak/contrast/noise/block/ring/rlevel/sat/motion/smooth_*/fps/is_hdr/is_cut/has_feed(/baseline_*/hue/warmth). Nothing in the payload says whether the noise value is a source estimate or scene statistics; other evidence may exist.
7. Observed strength-mult args: (0.5000, 1, 480p.mp4, 109.9392, 0.715, 1, 1, 0). Value 0.5 with share 0.715 and raw noise 0.7153: multiplier sits on the lower clamp, so a 0.715 share maps to the floor. Whether the mapping is intended is unknown; the packet warns share is not a calibrated noise value.
8. The packet's HUD values (grain source=0 output=0 strength=4.800 ...) show output=0 for all fresh frames. Not the owner's historical log; do not cite as such.

## Cases (each: fixture, procedure, oracle, call site, must-not-change, feasibility)
Oracle script v4: noise_feed_oracle.py. Verdicts PASS / PASS-PARTIAL / FAIL / UNKNOWN. UNKNOWN and PASS-PARTIAL are never full passes (exit 2); any FAIL exits 1. Self-test: 39 real assertions with negative counterexamples (assert-log.txt, exit 0). No wire field is required by the oracle.
- C0 malformed, nonfinite or unparsable HARNESS lines are counted (parse errors tracked, not silently dropped); any gives UNKNOWN. Strength valid flags are canonicalised (1/true/1.0, 0/false/0.0); anything else is rejected.
- C1 first live feed <=5s after the CURRENT file-loaded (prestart and prior-generation feeds excluded). C2 first live feed <=5s after each seek event. 5s is contract. No seek gives UNKNOWN.
- C3 is a FRESHNESS PROXY, not a per-frame proof. A gap over the authored MAX_AGE (0.25s) against frame-position events (trailing outage counted) is a certain miss, so FAIL. No gap gives UNKNOWN: a 4Hz feed over 30fps, or one feed reused for many frames, also passes the proxy. PASS only when frame-position events carry observed frame_id values and every one matches a live feed's frame value. Counts of unique ids never give PASS (arbitrary ids 1000..1299 do not match). Fewer than 30 frame events gives UNKNOWN.
- C4 provenance: no payload key means missing observability (UNKNOWN), not a proven algorithm failure; other external evidence may meet the contract. A candidate key is also UNKNOWN. Semantics must be settled against the solver spec. No new wire field is required.
- C5 fallback: needs a valid=0 strength event in the current load and latest (doc_gen, revision). None gives UNKNOWN (not exercised). With one, x1.0 gives PASS-PARTIAL (multiplier alone cannot certify shader neutrality); anything else FAIL.
- C6 multiplier within .5..1.5, never 0. C7 valid-vs-fallback: valid=0 at x1.0 is a legitimate fallback; a valid flag is not proof of provenance (PASS-PARTIAL at best). C5-C7 use only strength events after the current load and in the latest (doc_gen, revision), compared numerically (10 beats 9). Non-numeric doc_gen or revision rejects the event (C0 UNKNOWN).
- C8 freshness needs at least 3 live feeds all carrying a finite stamp, else UNKNOWN. Strict increase within each seek epoch gives PASS-PARTIAL only (a necessary proxy, not freshness proof). A stamp reset after a seek is legitimate because feeds are partitioned into epochs at seek events; a reset with no seek is FAIL. Equal noise values are never staleness. Stamp key names are assumptions.

| ID | Case | Fixture | Procedure | Oracle (must hold) | Call site | Must not change | Feasible here |
|---|---|---|---|---|---|---|---|
| F1 | Static scene | a looped still image (testsrc2 MOVES, so it is not static), 10s, 8-bit SDR, generated locally | run.sh-style single file | feed live <=5s; noise reading valid even when ~0 motion; no mult 0; cadence per frame; static must not read as "invalid" | photon.lua GS.tick_body, GS.last_noise_at | saved look, positive bounded grain | yes (software) |
| F2 | Flat colour | lavfi color=c=gray, no noise | same | noise ~0 is a valid source reading, not missing; mult stays in .5..1.5 (not 0, not silent off); shader factor finite (1e-30 gate kept) | photon-grain gr_push_params, gate 1e-30 | 1e-30 gate; do not use 1e-66 | yes |
| F3 | Scene cut | concat of two clips with different noise (NASA clip + gray) | seek not needed; cut at 5s | is_cut=true frame must not publish stale noise from the pre-cut scene; new reading within 5s of cut; has_feed not stuck | photon_publish_scene_feed, is_cut | manual suppression | yes |
| F4 | Seek | NASA480/1080 | seek to 8s exact and back to 1s | live feed <=5s after the seek event (C2); first post-seek payload is not the pre-seek payload (C8) | GS.paced_tick | doc_gen/revision identity | yes |
| F5 | Film grain vs compression noise (falsification/control, NOT a requirement from the contract) | same source at several CRFs, plus ffmpeg noise-filter grain as a synthetic control | run all | no assumption that CRF gives monotonic noise and no assumption of a perfect grain classifier. Record raw noise with block/ring per variant. Falsify only: a claim of source-noise tracking is refuted if reported noise is flat across a clearly noise-added control, or tracks block/ring alone. Report as observation, not pass/fail | noise estimate in tick_body | ring/block fields | partly: synthetic only; real film grain no |
| F6 | 10-bit | ffmpeg -pix_fmt yuv420p10le | run | feed live <=5s, same oracle; value scale must not be 8-bit-only | tick_body | bright/SDR/chrome | yes if mpv build decodes 10-bit; else mark not executed |
| F7 | HDR | PQ tagged clip (-color_trc smpte2084, bt2020) | run | is_hdr=true; mult in range; shader is_hdr factor .55 unchanged; no NaN | shader hook, hdr_black_gate | HDR handling | proposed only: no HDR display here |
| F8 | Invalid / stale input | feed message with has_feed=true but noise=nan, negative, >1, missing keys; feed not updated for N s | inject script-message photon-scene-feed via mpv IPC | receiver must reject or fall back to x1.0, never 0/NaN (contract: missing valid reading uses x1.0). PROPOSED, not contract: a 2s staleness limit and drop to has_feed=false are authored thresholds, to be settled with the solver | photon-scene-feed receiver, f.smooth_noise | manual override semantics | yes (IPC injection) |
| F9 | Rollback / error recovery | kill/reload photon.lua mid-play; drop photon-grain after a feed | script-message sequence | after rollback grain returns to prior look value, not stuck at last feed multiplier; revision identity preserved | photon-grain-set-strength-mult revision arg | doc_gen/revision | yes |
| F10 | Manual override | set manual suppression then run feed | script-message | feed must not override manual suppression | strength-mult receiver | manual suppression | yes |
| F11 | Provenance | any | inspect payload and any external evidence | contract: something explicit must distinguish source estimate from scene statistics; has_feed alone does not. Existing external provenance evidence may satisfy this. A new payload field is a PROPOSAL, not a required wire change. Absence of a key is UNKNOWN pending semantics; judge actual semantics, not key presence | photon_publish_scene_feed, scene_kv_encode | encode format backward compat | yes |
| F12 | Backend/latency | any | run on a real GPU | latency/load numbers | n/a | n/a | NO: needs real hardware; owner eyes accepts final |

## Executed vs proposed
Executed: reading packet, arithmetic above, oracle self-test (39 assertions, all pass, assert-log.txt), oracle run on fresh-480-events.json (baseline-run.txt): C1 FAIL, C2 FAIL (live feed 20.8s after the seek event), C3 UNKNOWN (4 frame events), C4 UNKNOWN (missing observability), C5 UNKNOWN (no fallback event), C6 PASS and C7 PASS-PARTIAL on one strength-mult event (weak), C8 UNKNOWN. Baseline C1 and C2 FAILs stand. Proposed, not run: F1-F12 fixtures against mpv. Not available: real GPU, owner eyes, product repo.

## Remaining gaps
No named product-repo acceptance test. Historical owner HUD log missing. 8-bit SDR NASA fixture only. After cases published, review the fix against these and report failures to the same W id.

## Authored assumptions (not contract)
MAX_AGE 0.25s and MIN_FRAMES 30 in C3; MIN_STAMPS 3 and stamp key names in C8; F8 2s staleness; synthetic control in F5; any new provenance field name. The 5s deadline, .5..1.5 range, x1.0 neutral fallback and 1e-30 gate are from PROBLEM.md. Real GPU not available; no real-GPU claim is made.

## Reuse
License: proposed MIT for the case text and script, pending owner confirmation (no license set by the owner). Baseline packet pin: 3e5b0f43c94b85d5ec761cd40259a906151b29f0. No third-party media bytes included.
Commands: `python3 noise_feed_oracle.py --selftest` (expects "39 assertions passed", exit 0); `python3 noise_feed_oracle.py results/480-photon/stdout.log` or an events JSON. Exit 0 all PASS, 1 any FAIL, 2 UNKNOWN or PASS-PARTIAL remain.
noise_feed_oracle.py sha256: abd7e0cb2c6b3351e4e3d4a9e4aeff5e16070c729279d53854942e2f4c0bc65b

## Embedded script (noise_feed_oracle.py)
```python
[product source removed 2026-12-25: 183 lines of product code; BLOCK 2536(a)]
```
