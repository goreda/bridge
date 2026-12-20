# rig — record schema v1

Boundary: **the simulator speaks from recorded observations; it is not Apple's behaviour.**

One record per line of JSON, append-only in `corpus/records.jsonl`.

| field | meaning |
|---|---|
| `v` | schema version, `1` |
| `surface` | what was observed, dotted: `<area>.<object>.<measure>` |
| `input` | what it was observed on: `file`, `raster` (WxH), `codec`, `quality`, `mux`, `hwdec`, `frames` |
| `observed.value` | number, or a word for a categorical surface |
| `observed.unit` | `ms`, `ms/frame`, `s`, `px`, `B`, `fps`, `count`, `frames`, `ratio`, `x`, `error`, `enum`, `stage` |
| `session` | stable token for one player session, `s-` plus 8 hex chars; the raw session id is not stored |
| `build` | first 12 chars of the build sha the session ran |
| `ts` | observation time, local +03:00 |
| `source` | `file:line` inside the package |
| `package` | package file name as received |
| `key` | identity of the observation (surface + input + value + session); re-feeding the same package adds nothing |
| `derived` | present only when the value is computed from recorded fields; `note` says the formula |

Masking: home paths become `/Users/<user>/…`, the account name becomes `<user>`, a media file name becomes `<media>.<ext>`, and the session id becomes the `s-…` token; only measurement fields are kept.

A surface with no record is **no coverage**. `rig run` prints `PASS`, `RED` (a record fell outside the expected range) or `GAP` (no record); `GAP` is never counted as green.

## Surfaces

**export** (43) — `lifecycle.<stage>` (open, plan, encoder, receipt, render-speed, render-tail, terminal, budget, colour, capability), `plan.codec|raster|quality|mux`, `budget.estimate|free|reserve|decision`, `colour.kind`, `encoder.opened`, `encoder.pix_fmt`, `encode.libavcodec` (ms/frame), `encode.error` (ffmpeg error code), `frame.step`, `frame.sum_ms` (derived: frame-step+encode), `frame.wall_ms` (derived: frameWall*1000/frames), `render.total`, `render.readback`, `decode.total`, `convert.sws`, `mux`, `frames.total`, `frames.counted`, `speed.fps|frame_wall_s|total_s|video_s|wall_per_video_min|ratio|open_to_first_frame_s`, `flush.s`, `output.bytes`, `outcome`.

**vt** (6) — `decode.current`, `decode.decoder`, `decode.vo_pixel_format`, `decode.drops`, `decode.delayed`, `decode.avsync`, plus `encode.opened` (only when the opened encoder really is videotoolbox; zero records so far).

**photon** (34) — `cost.window`, `frame_drop`, `vfps`, `path.kind` (sdr/hdr), `readback.<BK|GS|RG>.<shot|max|MB|fail>`, `readback.request`, `ffmpeg.wall`, `ffmpeg.spawns`, `vo.sum`, `module.version`, `grain.eff|gr_age|gr_en|crop|shot_ok|adaptive|floor|window|deadband|look|look_src|factory_strength|doc_gen`.

**ffmpeg** (3) — `build.version`, `build.encoders`, `build.x265.asm`.

**ui** (10) — `layout.display_w|display_h|overlay_h|fitted_h`, `zoom.factor`, `eyes.h`, `views.count`, `tracker.consumers`, `surround.why|enabled`.

**vr3d** (3) — `verify.verdict`, `shader.verdict`, `file.reset`.

**crop** (5) — `fit.target_h|target_aspect|observed_h|observed_aspect|physical_fit`.

**build** (9) — `stage.<name>` (seconds), `total.s`, `stages.s`, `update.elapsed_s`.

**engine** (3) — `launch.build`, `open.active`, `exit.clean`.
