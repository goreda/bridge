-- ================================================================
--  photon-common.lua - shared photon helpers
--  Owns: hue math, shader path, parameter and feed helpers
--  Answers: I40 · TRAP-09
--  Contract: photon bootstrap precedes require; live shader values use parameters
-- ================================================================
--  Rules: Callers bootstrap this module before it can be required.
--  Shared helper changes belong here, not in caller aliases.
local math_max, math_min = math.max, math.min

local M = {}

-- Bumped on breaking changes to public functions (signature change,
-- removal). Callers check after require() and refuse to run against an
-- unexpected version.
M.VERSION = 2
M.MIN_COMPATIBLE_VERSION = 1  -- lowest caller-expected VERSION this module satisfies

-- ================================================================
--  photon_clock: one clock for every tau, dwell, interval and ANIM bucket.
--  Live (script-opt photon-export unset): mp.get_time() and the real mpv timers, unchanged.
--  Export (photon-export=yes): the clock is the media time of the host's current request; timers are
--  virtual and fire in due order, each callback seeing its own scheduled time.
--  Host messages (all numbers are bounded safe integers; pts and origin are microseconds):
--    photon-export-reset <epoch> <pts_us> <origin_us>   new epoch (strictly greater), fixes the origin for that epoch,
--                                                       re-arms periodic timers from the pts; answered by photon-export-ready
--    photon-export-req <epoch> <ordinal> <pts_us> <origin_us>   ordinal strictly increasing, origin equal to the epoch's
--    photon-export-ack <epoch> <ordinal> <script>       sent once every settle check holds and no wall timer is pending
--    photon-export-fail <epoch> <ordinal> <script> <why>  any handler/timer/check error, unsupported catch-up, timeout
-- ================================================================
local export_on = mp.get_opt("photon-export") == "yes"
-- Epoch state: idle (no reset yet) -> draining (reset applied, old async work draining) -> ready
-- (drained, params reasserted, ready emitted). A req is accepted only in ready: new work must
-- never start while old-epoch commands can still be completing underneath. fail -> failed.
-- The host must send every decoded frame in order; steps beyond EXPORT_MAX_FRAME_STEP_S are
-- refused. No jump/seek/resume trajectory equivalence is claimed: identical pts streams only.
local ex = {epoch = nil, ordinal = -1, origin = 0, now = 0.0, failed = false, wall_pending = 0, gen = 0, state = "idle",
            joined = false}   -- export_join() opts this script runtime into answering export messages
local virtual_timers, pts_handlers, settle_checks, reset_handlers, virtual_seq = {}, {}, {}, {}, 0
M.EXPORT_SETTLE_DEADLINE_S = 30.0
M.EXPORT_MAX_CATCHUP = 1000
M.EXPORT_MAX_FRAME_STEP_S = (tonumber(mp.get_opt("photon-export-max-step-us")) or 1000000) / 1e6
local SAFE_INT = 9007199254740991
local function safe_int(v)
    return type(v) == "number" and v == v and v == math.floor(v) and math.abs(v) <= SAFE_INT
end
function M.export_mode() return export_on end
function M.export_gen() return ex.gen end   -- bumped by every reset; async completions compare it to fence old epochs
-- Replay session gate (v6.4): absolute replay setters are refused unless photon.lua has
-- opened a replay session for the CURRENT export epoch with a matching capture token.
-- The session lives in one shared user-data property so every script reads the same view;
-- it never survives an epoch change and never writes live profile/persisted preference.
-- A16 diagnostic: one line per gate decision that REFUSES, published as a client message so
-- the host's IPC capture sees it. Carries script name, Lua flavor, the numeric type/value of
-- this instance's epoch, the session's epoch part (never the token) and the three exact
-- equality booleans - enough to name the mismatching leg without logging the token.
-- r19/A19 (proven on Linux mpv 0.41, photon-owner-diag): the STRING getter on a FORMAT_NODE
-- user-data property returns the JSON-quoted node text ("\"1:tok\"", first byte 34) while the
-- NATIVE getter returns the actual value. Every identity/equality read of user-data must use
-- the native surface with an explicit type guard; a corrupt node type is a typed refuse,
-- never a strip/trim workaround. The write schema is unchanged (set_property writes read
-- back plain via native).
local function ud_string(key)
    local ok, v = pcall(mp.get_property_native, key)
    if not ok then return nil, "error" end
    if v == nil then return nil, "absent" end
    if type(v) ~= "string" then return nil, "type:" .. type(v) end
    return v, nil
end
local function replay_diag(where, raw, cur, eq_e, eq_t, eq_c)
    local raw_e = raw and raw:match("^(%d+):") or nil
    mp.commandv("script-message", "photon-replay-diag", mp.get_script_name(),
        (jit and jit.version) or _VERSION, where,
        type(cur), tostring(cur), tostring(raw_e),
        tostring(eq_e), tostring(eq_t), tostring(eq_c))
end
-- A16: the epoch is a number everywhere it is born (reset) and dies (here); compare it as a
-- safe-integer number, never as a stringified float. The token is opaque: exact string match.
-- r17 (real mpv 0.41, LabA diag): a setter read the SHARED session property nil while its own
-- replay-begin had already run - cross-client user-data visibility has no ordering guarantee
-- against the same script's message handling, so the property must not veto a session this
-- instance verified itself. The primary gate is the per-instance record the begin handler
-- writes below (same epoch+token validation, same lifetime); the property remains
-- cross-script observability for the host and a defense-in-depth veto ONLY when it is
-- present, non-empty and DISAGREES (or is corrupt). Absent/empty never vetoes.
local replay_session = nil
function M.replay_session_ok(epoch_s, token)
    local cur = M.export_epoch()
    local an = tonumber(epoch_s)
    local l = replay_session
    local eq_e = l ~= nil and an ~= nil and safe_int(an) and l.epoch == an
    local eq_t = l ~= nil and token ~= nil and tostring(token) == l.token
    local eq_c = l ~= nil and cur ~= nil and safe_int(cur) and cur == l.epoch
    -- A19 veto with REAL semantics on the proven native surface: property ABSENT = never
    -- opened anywhere (no veto; the per-instance record above is the gate). Empty string =
    -- a replay-end/reset CLOSED the shared session: veto even when this instance missed the
    -- end. A present value must parse and agree with epoch+token; wrong node type or an
    -- unparseable payload is corrupt shared state and refuses, it is never waved through.
    local raw, raw_err = ud_string("user-data/photon/replay-session")
    local veto = false
    if raw_err ~= nil and raw_err ~= "absent" then
        veto = true
    elseif raw ~= nil then
        if raw == "" then
            veto = true
        else
            local e, t = raw:match("^(%d+):(.+)$")
            local en = e and tonumber(e) or nil
            if en == nil or t == nil or not (safe_int(en) and an ~= nil and an == en)
                or token == nil or tostring(token) ~= t then
                veto = true
            end
        end
    end
    if not (eq_e and eq_t and eq_c) or veto then
        replay_diag("setter-gate", raw, cur, eq_e, eq_t, eq_c)
        -- A17 single next diagnostic: both getter surfaces at this same gate, shapes only -
        -- type, nil?, length, first byte code, ^digits: prefix-match. Never the token.
        local function shape(v)
            if v == nil then return "nil", "1", "-1", "-1", "false" end
            local tv = type(v)
            if tv ~= "string" then return tv, "0", "-1", "-1", "false" end
            local b0 = #v > 0 and string.byte(v, 1) or -1
            return tv, "0", tostring(#v), tostring(b0), tostring(v:match("^%d+:") ~= nil)
        end
        local st, sn, sl, sb, sp = shape(raw_err == nil and raw or nil)
        local nt, nn, nl, nb, np_ = shape(raw)
        mp.commandv("script-message", "photon-replay-diag2", mp.get_script_name(),
            st, sn, sl, sb, sp, nt, nn, nl, nb, np_)
        return false
    end
    return true
end

function M.export_epoch() return ex.epoch end   -- the actual reset epoch, nil before the first reset
function M.replay_token() return replay_session and replay_session.token or nil end   -- nil: no open replay session in this script
function M.export_active() return export_on end   -- export mode itself (clock/timers virtualized)
function M.export_ordinal() return ex.ordinal end   -- last accepted request ordinal, -1 before the first
function M.photon_clock()
    if export_on then return ex.now end
    return mp.get_time()
end
local function new_timer(delay, fn, period)
    virtual_seq = virtual_seq + 1
    local t = {interval = delay, fn = fn, period = period, running = true, seq = virtual_seq}
    t.due = ex.now + delay
    -- mpv timer semantics: stop/kill halt it; resume re-arms from now with the full interval;
    -- a stopped timer object stays registered, so a later resume fires again.
    function t:stop() self.running = false end
    function t:kill() self.running = false end
    function t:resume()
        if self.cancelled or self.inert then return end   -- a one-shot invalidated by reset, or a rejected timer, never runs
        self.due = ex.now + self.interval; self.running = true
    end
    virtual_timers[#virtual_timers + 1] = t
    return t
end
function M.timeout(delay, fn)
    if not export_on then return mp.add_timeout(delay, fn) end
    if type(delay) ~= "number" or delay ~= delay or delay < 0 then delay = 0 end
    return new_timer(delay, fn, nil)
end
function M.periodic(interval, fn)
    if not export_on then return mp.add_periodic_timer(interval, fn) end
    if type(interval) ~= "number" or interval ~= interval or interval <= 0 or interval == math.huge then
        mp.msg.error("photon-export: invalid periodic interval rejected")
        local dead = new_timer(1.0, fn, 1.0)
        dead.running = false; dead.inert = true   -- rejected: resume is a no-op
        return dead
    end
    return new_timer(interval, fn, interval)
end
-- Wall-clock delivery timer (async push retries, subprocess watchdogs). Live: plain mp.add_timeout.
-- Export: counted, so the barrier holds until it has run. The returned handle is cancellation-aware:
-- kill()/stop() release the count at once (a killed counted timer must not hold the barrier forever)
-- and resume() re-acquires it; a handle whose epoch has ended stays dead (the reset dropped its count).
-- Resume follows mpv semantics: it acts only after a stop/kill, re-arming from now with the full delay.
function M.wall_timeout(delay, fn)
    if not export_on then return mp.add_timeout(delay, fn) end
    ex.wall_pending = ex.wall_pending + 1
    local gen = ex.gen
    local pending = true   -- still counted against the barrier
    local h = {}
    local function release()
        if not pending then return end
        pending = false
        if gen == ex.gen then ex.wall_pending = ex.wall_pending - 1 end
    end
    local real = mp.add_timeout(delay, function()
        if gen ~= ex.gen then pending = false; return end   -- old epoch: reset already dropped its count; no side effects
        release()
        local ok = pcall(fn)
        if not ok then M.export_fail_current("wall timer error") end
    end)
    function h:kill() real:kill(); release() end
    function h:stop() real:stop(); release() end
    function h:resume()
        if pending or gen ~= ex.gen then return end   -- still counted, or epoch-dead: nothing to re-arm
        pending = true
        ex.wall_pending = ex.wall_pending + 1
        real:resume()
    end
    return h
end
function M.on_export_pts(fn) pts_handlers[#pts_handlers + 1] = fn end
function M.on_export_reset(fn) reset_handlers[#reset_handlers + 1] = fn end
function M.add_settle_check(fn) settle_checks[#settle_checks + 1] = fn end
-- Epoch drain: ready must not go out while async commands an older epoch launched are still
-- completing underneath (their Lua completion is generation-fenced, but the command itself may
-- already have reached the core). A drain check returns true when its script's old work is done;
-- the drained handler then reasserts the script's current parameters before ready is sent.
-- The drain poll is a wall poll: command completions arrive on mpv's real event loop.
local drain_checks, drained_handlers = {}, {}
function M.add_drain_check(fn) drain_checks[#drain_checks + 1] = fn end
function M.on_export_drained(fn) drained_handlers[#drained_handlers + 1] = fn end
-- bad_ord/bad_epoch: the offending request's ordinal and epoch when the
-- request itself is the failure and both parsed valid (defaults to the
-- current watermark/epoch so the message never reports ordinal 0 for a
-- failure that names an ordinal).
local function export_fail(why, bad_ord, bad_epoch)
    M.chain_oplog("export-fail", why)
    ex.failed = true
    mp.commandv("script-message", "photon-export-fail", tostring(bad_epoch or ex.epoch), tostring(bad_ord or ex.ordinal),
        mp.get_script_name(), why)
end
M.export_fail_current = export_fail
-- Catch-up depth: >0 while run_virtual_timers drains due timers for a
-- request. Chain mutations are only permitted before the first request of an
-- epoch or inside catch-up (both strictly before the settle/barrier read), so
-- nothing can rewrite glsl-shaders in the post-barrier capture window.
local catchup_depth = 0
-- Runs overdue timers in due order; each callback sees the clock at ITS scheduled time, then the clock lands on target.
-- Returns false (request must fail) when the catch-up is larger than the supported bound.
local function run_virtual_timers(target)
    local fired = 0
    catchup_depth = catchup_depth + 1
    while true do
        local best
        for _, t in ipairs(virtual_timers) do
            if t.running and t.due <= target and (not best or t.due < best.due or (t.due == best.due and t.seq < best.seq)) then best = t end
        end
        if not best then break end
        fired = fired + 1
        if fired > M.EXPORT_MAX_CATCHUP then return false end
        ex.now = best.due
        if best.period then best.due = best.due + best.period else best.running = false end
        local ok_, terr_ = pcall(best.fn)
        if not ok_ then catchup_depth = catchup_depth - 1 export_fail("timer error: " .. tostring(terr_)) return false end
    end
    catchup_depth = catchup_depth - 1
    ex.now = target
    return true
end
-- true when settled, false when still pending, nil when a check raised (immediate failure)
local function all_settled()
    if #settle_checks == 0 or ex.wall_pending > 0 then return false end
    for _, check in ipairs(settle_checks) do
        local ok, v = pcall(check)
        if not ok then return nil end
        if v ~= true then return false end
    end
    return true
end
-- Reset keeps every registered timer object: periodic timers re-arm from the new clock, one-shots are dropped,
-- one-shots are cancelled and cannot be resumed; stopped periodic timers stay stopped and can still be resumed.
-- Pending wall callbacks of the old epoch are fenced by generation: they neither write nor count nor fail the new epoch.
local function reset_to(epoch, at, origin)
    ex.epoch, ex.ordinal, ex.failed, ex.origin, ex.now = epoch, 0, false, origin, at   -- first legal ordinal is 1
    ex.gen, ex.wall_pending = ex.gen + 1, 0   -- fences every pending wall callback of the old epoch
    if M._chain_fence_pending then M._chain_fence_pending() end   -- old-epoch intent replies match nothing now
    local kept = {}
    for _, t in ipairs(virtual_timers) do
        if t.period then
            t.due = at + t.interval
            kept[#kept + 1] = t
        else
            t.running, t.cancelled = false, true   -- one-shots belong to their epoch
        end
    end
    virtual_timers = kept
    -- Handlers receive the full typed context (epoch, at, origin): a handler that takes fewer
    -- parameters simply ignores the rest. Passing only `at` once silently fed the epoch slot.
    for _, h in ipairs(reset_handlers) do
        if not pcall(h, epoch, at, origin) then ex.failed = true end
    end
    -- v12c observed-load receipt (TRACKER r5): a snapshot of the PLAYING
    -- side's load receipt as observed at reset ("<run>:<gen>:<path>" or
    -- "unknown"). This is NOT proof the exported bytes come from the same
    -- inode: an fd:// child load produces its own run/generation on its own
    -- receipt, and the exact source descriptor (dev/ino/size/mtime) travels
    -- and is compared on the host side. Never report this copy alone as
    -- source-binding completed. Every joined VM writes the same value, so
    -- the publish is idempotent across components.
    local lg = ud_string("user-data/photon/load-generation")
    -- `lg and lg:match(...)` would truncate the captures to one value; the
    -- if-block keeps all three.
    local run_s, gen_s, lg_path
    if lg then run_s, gen_s, lg_path = lg:match("^([^:]+):(%d+):(.*)$") end
    -- Canonical decimal only: the publisher never emits a leading zero, so
    -- an accepted "01"-style alias would make two wire spellings mean one
    -- generation. gen>=1 is required below, so "^[1-9]%d*$" IS the canonical
    -- set (oversized digit strings still fall at the safe_int check).
    if gen_s and not gen_s:match("^[1-9]%d*$") then gen_s = nil end
    local lg_gen = gen_s and tonumber(gen_s)
    if run_s and lg_gen and safe_int(lg_gen) and lg_gen >= 1 and lg_path and lg_path ~= "" then
        ex.observed_load = { run = run_s, gen = lg_gen, path = lg_path }
        mp.set_property("user-data/photon/export-observed-load", lg)
    else
        ex.observed_load = nil
        mp.set_property("user-data/photon/export-observed-load", "unknown")
    end
    return not ex.failed
end
-- Protocol handlers register only when a script opts in via export_join().
-- Scripts that must not answer export messages (hud) never join; a module
-- accidentally loaded as a script instance stays silent as well. Each joined
-- script must register at least one settle check: all_settled() is false on
-- an empty list, so joining without one fails the request rather than acking.
local function install_export_protocol()
    -- Replay session (v6.4): opens the absolute-setter gate for THIS export epoch only.
    -- The token is the look snapshot's capture_token; setters re-validate epoch+token on
    -- every call (replay_session_ok), so a stale session from an older epoch refuses by
    -- construction. Replay-end closes it; an epoch change invalidates it.
    mp.register_script_message("photon-replay-begin", function(epoch_s, token)
        local cur = M.export_epoch()
        local en = tonumber(epoch_s)
        local eq_c = cur ~= nil and en ~= nil and safe_int(cur) and safe_int(en) and cur == en
        local tok_ok = type(token) == "string" and token ~= ""
        if not (eq_c and tok_ok) then
            local draw = ud_string("user-data/photon/replay-session")
            replay_diag("replay-begin", draw, cur,
                en ~= nil and safe_int(en), tok_ok, eq_c)
            mp.commandv("script-message", "photon-replay-refused", tostring(epoch_s), "epoch-mismatch-or-empty-token")
            return
        end
        -- r17: the per-instance record is the gate (see replay_session_ok); the property is
        -- written for the host's readback and the disagreement veto. Numeric epoch is stored
        -- in canonical integer form, so a "1.0"-style wire spelling can never produce a
        -- session string the numeric gate would read back differently.
        replay_session = { epoch = en, token = token }
        mp.set_property("user-data/photon/replay-session", tostring(en) .. ":" .. token)
    end)
    mp.register_script_message("photon-replay-end", function()
        replay_session = nil
        mp.set_property("user-data/photon/replay-session", "")
    end)
    mp.register_script_message("photon-export-reset", function(epoch_s, pts_s, origin_s)
        local epoch, pts, origin = tonumber(epoch_s), tonumber(pts_s), tonumber(origin_s)
        if not (safe_int(epoch) and safe_int(pts) and safe_int(origin) and epoch > 0) then return end
        if ex.epoch and epoch <= ex.epoch then return end   -- stale or repeated reset never rolls the watermark back
        local rel = pts - origin
        if not safe_int(rel) then return end   -- the difference itself must stay a safe integer
        if reset_to(epoch, rel / 1e6, origin) then
            -- Replay sessions are epoch-scoped: a new epoch closes any open one, and
            -- stale pins keyed to the old epoch+token refuse by construction.
            replay_session = nil
            mp.set_property("user-data/photon/replay-session", "")
            ex.state = "draining"
            local my_epoch, started = epoch, mp.get_time()
            local ran_handlers = false
            local function drain_poll()
                if ex.epoch ~= my_epoch or ex.failed then return end   -- superseded or failed
                for _, check in ipairs(drain_checks) do
                    local ok, v = pcall(check)
                    if not ok then export_fail("drain check error") return end
                    if v ~= true then
                        if mp.get_time() - started > M.EXPORT_SETTLE_DEADLINE_S then
                            export_fail("drain timeout")
                        else
                            mp.add_timeout(0.002, drain_poll)   -- barrier poll only; never feeds a look value
                        end
                        return
                    end
                end
                if not ran_handlers then
                    ran_handlers = true
                    for _, h in ipairs(drained_handlers) do
                        if not pcall(h) then export_fail("drained handler error") return end
                        if ex.failed then return end   -- handler failed the epoch via a returned error, not a throw
                    end
                    -- Handlers may have started new counted work; re-verify the drain before ready.
                    drain_poll()
                    return
                end
                if ex.wall_pending > 0 then
                    if mp.get_time() - started > M.EXPORT_SETTLE_DEADLINE_S then
                        export_fail("drain timeout")
                    else
                        mp.add_timeout(0.002, drain_poll)
                    end
                    return
                end
                ex.state = "ready"
                mp.commandv("script-message", "photon-export-ready", tostring(my_epoch), mp.get_script_name())
            end
            drain_poll()
        else
            export_fail("reset handler error")
        end
    end)
    mp.register_script_message("photon-export-req", function(epoch_s, ord_s, pts_s, origin_s)
        local epoch, ord, pts, origin = tonumber(epoch_s), tonumber(ord_s), tonumber(pts_s), tonumber(origin_s)
        if not (safe_int(epoch) and safe_int(ord) and safe_int(pts) and safe_int(origin) and ord >= 0) then return end
        if epoch ~= ex.epoch or ord <= ex.ordinal or ex.failed then return end   -- stale, repeated, reordered or failed
        if ex.state ~= "ready" then export_fail("request before ready", ord, epoch) return end   -- drain/reassert still in flight
        -- Host contract: strict next ordinal, one in-flight request until this script's ack.
        if ord ~= ex.ordinal + 1 then export_fail("ordinal skip", ord, epoch) return end
        ex.ordinal = ord
        ex.state = "inflight"
        M.chain_oplog("req-accept", "pts=" .. tostring(pts))
        if origin ~= ex.origin then export_fail("origin changed within epoch") return end
        local rel = pts - origin
        if not safe_int(rel) then export_fail("pts-origin out of range") return end
        local target = rel / 1e6
        if target < ex.now then export_fail("backward pts") return end
        if target - ex.now > M.EXPORT_MAX_FRAME_STEP_S then export_fail("pts step exceeds max frame step") return end
        -- pts handlers first: they publish the request's film position/state, which the
        -- catch-up timers below must see (a timer firing at its scheduled clock reads the
        -- position of the request that clock belongs to, not the previous request's).
        for _, h in ipairs(pts_handlers) do
            if not pcall(h, target) then export_fail("handler error") return end
        end
        if not run_virtual_timers(target) then
            if not ex.failed then export_fail("unsupported timer catch-up") end
            return
        end
        local started, my_ord, my_epoch = mp.get_time(), ord, epoch
        local function poll()
            if ex.epoch ~= my_epoch or ex.ordinal ~= my_ord or ex.failed then return end   -- superseded or failed
            local settled = all_settled()
            if settled == nil then export_fail("settle check error")
            elseif settled then
                ex.state = "ready"
                M.chain_oplog("export-ack", "-")
                mp.commandv("script-message", "photon-export-ack", tostring(my_epoch), tostring(my_ord), mp.get_script_name())
            elseif mp.get_time() - started > M.EXPORT_SETTLE_DEADLINE_S then
                export_fail("settle timeout")
            else
                mp.add_timeout(0.002, poll)   -- barrier poll only; never feeds a look value
            end
        end
        poll()
    end)
end

-- A script runtime answers export messages only after calling this. Call it
-- once during init when export mode is on; a no-op otherwise.
function M.export_join()
    if not export_on or ex.joined then return end
    ex.joined = true
    -- Readers must distinguish "zero skips" from "property never set".
    mp.set_property("user-data/photon/export-chain-skips", "0")
    install_export_protocol()
end

-- Post-require version check every caller used to inline (only the script
-- name in the error differed). Returns true if compatible, false after
-- logging via mp.msg.error. Callers must still `return` themselves on
function M.check_version(caller_name, required_version)
    if not M.VERSION or M.VERSION < required_version
        or (M.MIN_COMPATIBLE_VERSION or M.VERSION) > required_version then
        mp.msg.error(string.format(
            "%s: photon-common version mismatch - expected VERSION %d, loaded %s. This script is disabled.",
            caller_name, required_version, tostring(M.VERSION)))
        return false
    end
    return true
end

-- Adaptive test seam: not run, no native check.
-- Decoded h is the unrotated source raster; output h is the VO raster.
-- Decline rotated/missing/zero rasters, never substitute screenshot dimensions.
local adaptive_raster_log = nil
function M.adaptive_rasters()
    -- Assumed from mpv property naming, check on the Mac; not binary-confirmed.
    local function read(name)
        local ok, value = pcall(mp.get_property_native, name)
        return ok and type(value) == "table" and value or nil
    end
    local src, source = read("video-dec-params"), "video-dec-params"
    if not src or type(src.h) ~= "number" or src.h ~= src.h or src.h <= 0 or src.h == math.huge
        or type(src.w) ~= "number" or src.w ~= src.w or src.w <= 0 or src.w == math.huge then
        src, source = read("video-params"), "video-params"
    end
    local out = read("video-out-params")
    local function positive(v)
        return type(v) == "number" and v == v and v > 0 and v < math.huge
    end
    -- Rendered picture raster in physical (backing) pixels, mpv 0.41
    -- vo_gpu-next on macOS, source-verified call chain:
    --  video/out/vulkan/context_mac.m mac_vk_control(VO_EVENT_RESIZE)
    --    -> window.framePixel (backing px) -> ra_vk_ctx_resize
    --    (vulkan/context.c) sets vo->dwidth/dheight in backing pixels on
    --    every window resize. gpu-next has no other Cocoa RA context in
    --    v0.41 (gpu/context.c context list): macvk is the only mac path.
    --  vo_gpu_next resize() -> vo_get_src_dst_rects -> mp_get_src_dst_rects
    --    (aspect.c) computes the video dst rect and OSD borders from
    --    dwidth/dheight incl. keepaspect letterbox, zoom, pan, crop.
    --  osd-dimensions (command.c mp_property_osd_dim) exposes that mp_osd_res:
    --    w/h = window in backing px, ml/mr/mt/mb = borders. The picture area
    --    is w-ml-mr by h-mt-mb, already physical pixels: no hidpi multiplier.
    local osd = read("osd-dimensions")
    if type(osd) == "table" and positive(osd.w) and positive(osd.h) then
        local pw = osd.w - (tonumber(osd.ml) or 0) - (tonumber(osd.mr) or 0)
        local ph = osd.h - (tonumber(osd.mt) or 0) - (tonumber(osd.mb) or 0)
        if pw > 0 and ph > 0 then
            out = { w = pw, h = ph, osd_picture = true }
        end
    end
    if type(src) ~= "table" or type(out) ~= "table"
        or not positive(src.h) or not positive(src.w) or not positive(out.h)
        or (tonumber(src.rotate) or 0) % 360 ~= 0 then
        if adaptive_raster_log ~= "unavailable" then
            adaptive_raster_log = "unavailable"
            mp.msg.info("photon adaptive rasters: unavailable, static fallback mpv=" .. tostring(mp.get_property("mpv-version")))
        end
        return nil
    end
    -- Effective 16:9-equivalent source height avoids classifying cropped scope as SD.
    local effective_h = math.max(src.h, src.w * 9 / 16)
    local identity = source .. ":" .. tostring(src.w) .. "x" .. tostring(src.h)
        .. ":effective=" .. tostring(effective_h) .. ":out=" .. tostring(math.floor(out.w + 0.5))
        .. "x" .. tostring(math.floor(out.h + 0.5)) .. (out.osd_picture and "/osd-dimensions" or "/video-out-params")
    if identity ~= adaptive_raster_log then
        adaptive_raster_log = identity
        mp.msg.info("photon adaptive rasters: " .. identity .. " mpv=" .. tostring(mp.get_property("mpv-version")))
    end
    return src.h, out.h, source, effective_h, src.w, out.w
end

-- Instrument-derived, Mac-pending; measured rows only, no k above1080.
local ADAPTIVE_LOW_K = {{480, .70}, {720, .93}, {1080, 1.00}}
function M.adaptive_strength_k(h)
    if type(h) ~= "number" or h ~= h or h <= 0 or h >= 1080 then return nil end
    if h <= 480 then return .70 end
    for i = 2, #ADAPTIVE_LOW_K do
        local lo, hi = ADAPTIVE_LOW_K[i - 1], ADAPTIVE_LOW_K[i]
        if h <= hi[1] then
            local t = math.log(h / lo[1]) / math.log(hi[1] / lo[1])
            return math.max(.70, math.min(1.00, math.floor((lo[2] + t * (hi[2] - lo[2])) * 100 + .5) / 100))
        end
    end
    return nil
end

M.HUE_EMA_ALPHA = 0.08

function M.clamp(v, lo, hi)
    return math_max(lo, math_min(hi, v))
end

-- Lerp between two hues on the wraparound wheel, short way around
-- (e.g. 0.99 -> 0.01 crosses 0, not 0.5).
function M.lerp_hue(a, b, t)
    if a == nil or b == nil then return nil end
    local d = b - a
    if d > 0.5 then d = d - 1.0
    elseif d < -0.5 then d = d + 1.0 end
    local h = a + d * t
    if h < 0 then h = h + 1.0
    elseif h >= 1.0 then h = h - 1.0 end
    return h
end

-- Shortest circular distance between two hues (0..0.5).
function M.hue_circular_dist(a, b)
    local d = math_max(a, b) - math_min(a, b)
    if d > 0.5 then d = 1.0 - d end
    return d
end

-- RGB (0..1 each) to hue in degrees, 0=red/120=green/240=blue. nil on
-- gray/achromatic input (max==min), same "no hue" contract as every hue
-- source in this family.
function M.rgb_to_hue_deg(r, g, b)
    local mx, mn = math_max(r, g, b), math_min(r, g, b)
    local d = mx - mn
    if d <= 0 then return nil end
    if mx == r then return 60.0 * (((g - b) / d) % 6.0)
    elseif mx == g then return 60.0 * (((b - r) / d) + 2.0)
    else return 60.0 * (((r - g) / d) + 4.0) end
end

-- Circular mean of hue angles (0-360): mean of unit vectors, so
-- wraparound near 0/360 (red tones) doesn't average to ~180.
function M.circular_mean_hue(hues_deg)
    if #hues_deg == 0 then return nil end
    local sum_cos, sum_sin = 0.0, 0.0
    for _, h in ipairs(hues_deg) do
        local rad = h * math.pi / 180.0
        sum_cos = sum_cos + math.cos(rad)
        sum_sin = sum_sin + math.sin(rad)
    end
    local mean_deg = math.atan2(sum_sin, sum_cos) * 180.0 / math.pi
    if mean_deg < 0 then mean_deg = mean_deg + 360.0 end
    return mean_deg
end

-- <config-dir>/shader/, with trailing slash, or nil if unset.
function M.shader_dir()
    local dir = mp.get_property("config-dir")
    if not dir then return nil end
    return dir:gsub("[/\\]+$", "") .. "/shader/"
end

local shader_dir_ready = false

-- <config-dir>/shader/<name>.glsl for one fixed shader file. A shader
-- path must stay stable for the whole mpv session: vo_gpu_next caches
-- parsed user shaders by path, so rewriting a file under the same path
function M.shader_path(name)
    local dir = M.shader_dir()
    if not dir then return nil end
    if not shader_dir_ready then
        os.execute(string.format('mkdir -p "%s" 2>/dev/null || mkdir "%s" >nul 2>nul', dir, dir))
        shader_dir_ready = true
    end
    return dir .. name .. ".glsl"
end

-- Dedups the caller's own current path(s) in a glsl-shaders list and
-- strips legacy photon A/B slot files (photon-*-shader-a/b.glsl and
-- photon-negativ-*-a/b.glsl) left behind by the pre-PARAM scheme — no
-- Atomic-per-op, own-path-only glsl-shaders reassert. The list is shared across
-- script THREADS: any multi-op read-modify-write span (a stale snapshot used to
-- compute removals, or a whole-list rewrite) loses other scripts' concurrent
-- updates (LabA nd: 11/100 exports silently missing grain or sharp while all 5
-- scripts acked). Every op below is idempotent and converges under any
-- interleaving: removes target only legacy A/B slot files (pure path predicate)
-- and the caller's own paths; the add then (re)positions the own path.
-- add_op is 'pre' or 'append' (change-list has no positional insert).
-- Own-path registry: exact absolute paths these scripts added, published per
-- kind into the SHARED mpv property space (user-data/photon-chain/own/<kind>).
-- A Lua-local table cannot work: every mpv script runs its own Lua state, so
-- each script's required copy of this module is private; the property space
-- is the only shared channel. One writer per kind (the owning script), one
-- reader (the photon order owner). Ownership is EXACT PATH, never basename:
-- a foreign shader that happens to share a photon basename is not ours and
-- is never moved, deduped, or removed by the order owner.
local function publish_own_path(kind, path)
    mp.set_property("user-data/photon-chain/own/" .. kind, path or "")
end
function M.own_path(kind)
    local v, err = ud_string("user-data/photon-chain/own/" .. kind)
    if err ~= nil or v == "" then return nil end
    return v
end

-- Registration without mutation: publishes the exact path this script would
-- add. The periodic heals call it every tick so the order owner's map is
-- populated even when the shader is already in the chain and no reassert
-- (and therefore no registry write) happens. Metadata only: never touches
-- the chain, so it is permitted in any window.
-- Skipped out-of-window mutation attempts are also published (producer/LabA
-- read this property; the Lua field alone is invisible across script states).
local function note_chain_skip()
    M.export_chain_skips = (M.export_chain_skips or 0) + 1
    mp.set_property("user-data/photon/export-chain-skips", tostring(M.export_chain_skips))
end

-- ── chain-op oplog (A20) ─────────────────────────────────────────
--  Capped in-memory ring of chain-relevant events (mutations, export
--  req/ack/fail, reconcile decisions) so the FIRST failing replay run
--  yields a fault-localized trace instead of another statistical round.
--  Each line carries wall ms (mp.get_time: one process clock across
--  every script thread), epoch and ordinal, so cross-script op and ACK
--  order reconstructs from the dump alone. Basenames only, never full
--  paths (same surface rule as owner_diag_once). Dump is pull-based:
--  broadcast photon-chain-oplog-dump <tag> and every photon script
--  streams its ring oldest-first as photon-chain-oplog client messages.
local oplog = { buf = {}, n = 0, wpos = 1, cap = 256 }
local oplog_seq = 0
local oplog_clock = (type(mp.get_time) == "function") and mp.get_time or os.clock
local oplog_dump_registered = false
local function chain_oplog_dump(tag)
    tag = tostring(tag or "")
    local live = math.min(oplog.n, oplog.cap)
    local start = ((oplog.n - live) % oplog.cap) + 1
    for i = 0, live - 1 do
        local idx = ((start - 1 + i) % oplog.cap) + 1
        mp.commandv("script-message", "photon-chain-oplog", tag,
            tostring(i), mp.get_script_name(), oplog.buf[idx])
    end
    mp.commandv("script-message", "photon-chain-oplog-end", tag,
        mp.get_script_name(), tostring(live))
end
-- 16-hex digest of a chain list for oplog rows: enough to tell two
-- snapshots apart in a trace, short enough to keep lines readable.
function M.chain_digest(list)
    if type(list) ~= "table" then return "-" end
    local h = M.sha256_hex(table.concat(list, "\n"))
    return h and h:sub(1, 16) or "-"
end

function M.chain_oplog(kind, detail)
    if not oplog_dump_registered then
        oplog_dump_registered = true
        mp.register_script_message("photon-chain-oplog-dump", chain_oplog_dump)
    end
    oplog_seq = oplog_seq + 1
    local base = function(p)
        return p and (tostring(p):match("([^/\\]+)$") or tostring(p)) or "-"
    end
    -- Fractional ms + per-script monotonic seq: equal-ms rows across scripts
    -- are a tie, not an order; the seq orders a script's own rows exactly.
    local line = string.format("%.3f|%06d|e=%s|o=%s|%s|%s",
        oplog_clock() * 1000, oplog_seq,
        tostring(ex.epoch), tostring(ex.ordinal),
        tostring(kind), base(detail))
    oplog.buf[oplog.wpos] = line
    oplog.wpos = (oplog.wpos % oplog.cap) + 1
    oplog.n = oplog.n + 1
end

-- ── A20/B1 single-writer chain intents (export mode only) ────────
--  In export mode components never touch glsl-shaders: an own-path change
--  becomes an INTENT to the photon chain owner carrying the epoch/ordinal/
--  replay-token context AND this script's full atomic desired own-path set
--  (newline-joined exact paths; sharp main+temporal is two). The owner
--  applies the one canonical mutation and replies after its readback with
--  the full context echoed; this script's export ACK waits on that reply.
--  Pending is an exact-context map (epoch+token+ordinal+seq): a reply
--  completes only its own intent, exactly once; stale/duplicate/forged
--  replies are ignored, never counted. Reset fences every pending intent of
--  the old epoch. A matched refusal fails the epoch closed.
local chain_send_intent   -- forward: the future-ordinal retry timer below re-sends through it
local chain_pending = {}
local chain_pending_n = 0
local chain_intent_seq = 0
local chain_intent_handler_on = false
local own_desired = {}   -- this script's enabled own exact paths
local function own_desired_payload()
    local t = {}
    for p in pairs(own_desired) do t[#t + 1] = p end
    table.sort(t)   -- deterministic wire form; order carries no meaning
    return table.concat(t, "\n")
end
local function chain_applied(rep_epoch, rep_ord, rep_token, seq_s, result, digest)
    local seq = tonumber(seq_s)
    local ctx = seq and chain_pending[seq] or nil
    if ctx == nil or ctx.spent
        or tostring(rep_epoch) ~= tostring(ctx.epoch)
        or tostring(rep_ord) ~= tostring(ctx.ordinal)
        or tostring(rep_token) ~= tostring(ctx.token) then
        M.chain_oplog("applied-ignored", tostring(seq_s))   -- stale/dup/forged: never counted
        return
    end
    M.chain_oplog("intent-applied", tostring(result) .. "|" .. tostring(digest or "-"))
    if result == "future-ordinal" and export_on and not ex.failed
        and tostring(rep_ord) == tostring(ex.ordinal) and M.glsl_mutation_permitted() then
        -- The owner has not accepted this request yet (message order), so
        -- this is not a fault: retry deterministically on the barrier
        -- clock. The SPENT entry stays in chain_pending across the retry
        -- gap: the settle barrier must never observe zero pending between
        -- the refusal and the re-send, or this script could ack a request
        -- whose intent never landed (the retry would then be blocked by the
        -- post-ack mutation gate and the change silently lost). The retry
        -- swaps in its fresh pending entry atomically; the settle deadline
        -- bounds the wait if the request never reaches the owner.
        ctx.spent = true
        M.chain_oplog("intent-retry", tostring(seq_s))
        local armed_epoch, armed_ord = ex.epoch, ex.ordinal
        mp.add_timeout(0.004, function()
            -- Generation/ctx fence: reset_to swaps chain_pending (fence), so a
            -- callback armed before a reset finds its spent entry gone and is a
            -- no-op -- it must never decrement the new epoch's count or re-send
            -- an old-epoch intent. Identity, epoch and ordinal must all match.
            if not (export_on and not ex.failed) then return end
            if ex.epoch ~= armed_epoch or ex.ordinal ~= armed_ord then return end
            if chain_pending[seq] ~= ctx then return end
            -- token fence: a same-epoch replay-end/begin rotates the token
            -- without fencing the pending map, so identity/epoch/ordinal alone
            -- still match; re-sending under the rotated token is forbidden
            -- (the spent entry stays and the settle deadline bounds the wait).
            if tostring(M.replay_token() or "-") ~= tostring(ctx.token) then return end
            if not M.glsl_mutation_permitted() then return end
            chain_pending[seq] = nil
            chain_pending_n = chain_pending_n - 1
            chain_send_intent()
        end)
        return
    end
    chain_pending[seq] = nil
    chain_pending_n = chain_pending_n - 1
    if result ~= "ok" and export_on and not ex.failed then
        export_fail("chain intent refused: " .. tostring(result))
    end
end
function M.chain_intent_pending() return chain_pending_n > 0 end
function chain_send_intent()
    if not chain_intent_handler_on then
        chain_intent_handler_on = true
        mp.register_script_message("photon-chain-applied", chain_applied)
        M.add_settle_check(function() return chain_pending_n == 0 end)
    end
    chain_intent_seq = chain_intent_seq + 1
    chain_pending[chain_intent_seq] = { epoch = ex.epoch, ordinal = ex.ordinal, token = M.replay_token() or "-" }
    chain_pending_n = chain_pending_n + 1
    local payload = own_desired_payload()
    M.chain_oplog("intent-sent", payload ~= "" and payload:gsub("\n", ",") or "<none>")
    mp.commandv("script-message-to", "photon", "photon-chain-intent",
        tostring(ex.epoch), tostring(ex.ordinal),
        tostring(M.replay_token() or "-"),
        payload, mp.get_script_name(), tostring(chain_intent_seq))
end
local function chain_fence_pending()
    chain_pending, chain_pending_n = {}, 0   -- old-epoch replies now match nothing
end
M._chain_fence_pending = chain_fence_pending

function M.glsl_register_own(path)
    if not path then return end
    M.chain_oplog("register-own", path)
    publish_own_path(path:match("([^/\\]+)$") or path, path)
end

function M.glsl_reassert(own_paths, add_op, add_path)
    if not add_path then return end
    local kind = add_path:match("([^/\\]+)$") or add_path
    if not M.glsl_mutation_permitted() then
        M.chain_oplog("skip-reassert", kind)
        note_chain_skip()
        return
    end
    if export_on then
        publish_own_path(kind, add_path)   -- registry kept for live readers and diag
        for _, p in ipairs(own_paths) do if p then own_desired[p] = nil end end
        own_desired[add_path] = true
        M.chain_oplog("reassert-intent", kind)
        chain_send_intent()
        return
    end
    M.chain_oplog("reassert-" .. tostring(add_op), kind)
    local root = add_path:match("^(.*)[/\\]") or ""
    local raw = mp.get_property_native("glsl-shaders") or {}
    for _, p in ipairs(raw) do
        local base = p:match("([^/\\]+)$") or p
        local dir = p:match("^(.*)[/\\]") or ""
        -- Legacy transition cleanup is narrowed to OUR OWN shader directory
        -- (the directory of the shader being added): a foreign shader with a
        -- photon-looking legacy name in any other directory stays untouched.
        if dir == root and (base:match("^photon%-.+%-shader%-[ab]%.glsl$")
            or base:match("^photon%-negativ%-.+%-[ab]%.glsl$")) then
            mp.commandv("change-list", "glsl-shaders", "remove", p)
            M.chain_oplog("remove-legacy", base)
        end
    end
    for _, p in ipairs(own_paths) do
        if p then
            mp.commandv("change-list", "glsl-shaders", "remove", p)
            M.chain_oplog("remove-own", p)
        end
    end
    publish_own_path(kind, add_path)
    if export_on then
        mp.msg.info("[chain-op] reassert script=" .. mp.get_script_name() .. " kind=" .. kind .. " path=" .. add_path)
    end
    local add_ret = mp.commandv("change-list", "glsl-shaders", add_op, add_path)
    M.chain_oplog("add-status", kind .. "|ret=" .. tostring(add_ret) .. "|after=" .. M.chain_digest(mp.get_property_native("glsl-shaders")))
end

-- Removes exactly the given own paths (disable path counterpart of glsl_reassert).
-- Chain mutation contract: in export mode these scripts may only change
-- glsl-shaders before the first request of an epoch (frozen-look install,
-- reset reconcile) or during request catch-up (virtual timers run before the
-- settle/barrier read). After the barrier has read the chain, nothing here
-- may mutate it in the capture window: a post-barrier rewrite would
-- invalidate the chain the capture was verified against. Live mode is
-- unaffected.
function M.glsl_mutation_permitted()
    if not export_on then return true end
    -- ordinal 0: pre-first-request install window. state "inflight": this
    -- script accepted a request and has not acked it yet (covers catch-up
    -- AND the settle phase — both strictly before this script's ack, and the
    -- producer reads the chain back only after ALL acks, so a settle-phase
    -- reconcile still lands inside the barrier).
    return ex.ordinal < 1 or catchup_depth > 0 or ex.state == "inflight"
end

function M.glsl_remove_own(own_paths)
    if not M.glsl_mutation_permitted() then
        M.chain_oplog("skip-remove", "-")
        note_chain_skip()
        return
    end
    if export_on then
        for _, p in ipairs(own_paths) do if p then own_desired[p] = nil end end
        M.chain_oplog("remove-intent", "-")
        chain_send_intent()
        return
    end
    for _, p in ipairs(own_paths) do
        if p then
            M.chain_oplog("remove-own", p)
            mp.commandv("change-list", "glsl-shaders", "remove", p)
            publish_own_path(p:match("([^/\\]+)$") or p, "")
        end
    end
    M.chain_oplog("remove-after", M.chain_digest(mp.get_property_native("glsl-shaders")))
end

function M.ensure_glsl_list_sane(shaders, paths)
    local own = {}
    for _, p in ipairs(paths) do
        if p then own[p] = true end
    end
    local seen, out = {}, {}
    for _, p in ipairs(shaders) do
        local base = p:match("([^/\\]+)$") or p
        if base:match("^photon%-.+%-shader%-[ab]%.glsl$")
            or base:match("^photon%-negativ%-.+%-[ab]%.glsl$") then
            -- legacy A/B slot file: drop
        elseif own[p] then
            if not seen[p] then table.insert(out, p); seen[p] = true end
        else
            table.insert(out, p)
        end
    end
    return out
end

-- Pushes one effect's live values into the shared glsl-shader-opts
-- key/value list, targeted per shader file as "basename/KEY=value".
-- Uses change-list ... add (upsert) so other scripts' keys survive;
local push_last_payload = {}
function M.push_params(prefix, fields, force)
    local parts, cmp = {}, {}
    for _, f in ipairs(fields) do
        local key, value, kind = f[1], f[2], f[3]
        if kind == "i" then
            parts[#parts + 1] = string.format("%s/%s=%d", prefix, key, value)
            cmp[#cmp + 1] = string.format("%s=%d", key, value)
        else
            parts[#parts + 1] = string.format("%s/%s=%.6f", prefix, key, value)
            cmp[#cmp + 1] = string.format("%s=%.5f", key, value)
        end
    end
    local cmp_payload = table.concat(cmp, ",")
    if not force and push_last_payload[prefix] == cmp_payload then return false end
    -- A synchronous command can FAIL without throwing: check the result. The dedup cache is
    -- updated only after the core accepted the write; an export that cannot write is failed,
    -- never silently drifted from the core's actual state.
    local ok, err = mp.commandv("change-list", "glsl-shader-opts", "add", table.concat(parts, ","))
    if ok == nil or ok == false then
        if export_on then M.export_fail_current("push_params command error: " .. tostring(err)) end
        return nil, err
    end
    push_last_payload[prefix] = cmp_payload
    return true
end

-- The dedup cache mirrors only full-map pushes; a single-param write (an async bucket push) or an
-- epoch boundary makes the core's actual state uncertain. Invalidate forces the next push_params.
function M.push_params_invalidate(prefix) push_last_payload[prefix] = nil end

-- Decodes a "key=value;key=value;..." photon-scene-feed payload. A
-- missing field is absent from the table, not nil-valued.
function M.scene_kv_decode(payload)
    local parsed = {}
    for key, value in payload:gmatch("([%w_]+)=([^;]*)") do
        parsed[key] = value
    end
    return parsed
end

-- Encodes a payload from {key, value, kind} triples, kind is "num"
-- (%.4f) or "bool"/nil (tostring). A nil value omits the key entirely —
-- absence is structural, not a magic empty value. Write side of the
function M.scene_kv_encode(fields)
    local parts = {}
    for _, f in ipairs(fields) do
        local key, value, kind = f[1], f[2], f[3]
        if value ~= nil then
            if kind == "num" then
                parts[#parts + 1] = key .. "=" .. string.format("%.4f", value)
            else
                parts[#parts + 1] = key .. "=" .. tostring(value)
            end
        end
    end
    return table.concat(parts, ";")
end

-- Smooths a hue toward a new sample, snapping on a cut or first sample.
-- scale converts to/from lerp_hue's native 0..1 range (360.0 for 0..360
-- callers).
function M.smooth_hue(current, raw, alpha, snap, scale)
    if snap or current == nil then return raw end
    scale = scale or 1.0
    return M.lerp_hue(current / scale, raw / scale, alpha) * scale
end

-- Fresh char_track state table with all four fields at the same neutral
-- default and no pending dwell. Completes the construct/track/reset trio.
function M.new_char_state(default)
    return {signal = default, committed = default, rendered = default, dwell_start = nil}
end

-- Resets one char_track state table to a neutral default, no pending
-- dwell. Callers that iterate several parameters keep the loop; only the
-- per-state body is shared.
function M.reset_char_state(state, default)
    state.signal = default; state.committed = default
    state.rendered = default; state.dwell_start = nil
end

-- Long-EMA's raw into state.signal, holds state.committed until signal
-- drifts past dead_zone for dwell_min seconds (or a cut), then eases
-- state.rendered toward committed (faster after a cut).
function M.char_track(state, raw, now, dt, is_cut, tau, dead_zone, dwell_min, ease_tau, cut_ease_tau)
    local alpha = 1.0 - math.exp(-dt / tau)
    state.signal = state.signal + alpha * (raw - state.signal)

    local drift = math_max(state.signal, state.committed) - math_min(state.signal, state.committed)
    if drift <= dead_zone and not is_cut then
        state.dwell_start = nil
    else
        if state.dwell_start == nil then state.dwell_start = now end
        local held = now - state.dwell_start
        if is_cut or held >= dwell_min then
            state.committed = state.signal
            state.dwell_start = nil
        end
    end

    local ease_alpha = 1.0 - math.exp(-dt / (is_cut and cut_ease_tau or ease_tau))
    state.rendered = state.rendered + ease_alpha * (state.committed - state.rendered)
    return state.rendered
end

-- Exponential smoothing, different time constant for rising
-- (tau_attack) vs falling (tau_release) target.
function M.asym_smooth(current, target, tau_attack, tau_release, dt)
    local tau = (target > current) and tau_attack or tau_release
    local alpha = 1.0 - math.exp(-dt / tau)
    return current + alpha * (target - current)
end

-- Provisional C trace: explicit opt-in, independent per-script rings.
-- No timer, screenshot or probe cadence change. Clean shutdown flush only.
local trace_rows, trace_dropped, trace_seq = {}, 0, 0
function M.trace_record(kind, fields)
    if mp.get_opt("gor-stress-trace") ~= "true" then return end
    trace_seq = trace_seq + 1
    local row = fields or {}
    row.kind, row.seq, row.uptime_s = kind, trace_seq, mp.get_time()
    row.script = mp.get_script_name()
    if #trace_rows == 512 then table.remove(trace_rows, 1); trace_dropped = trace_dropped + 1 end
    trace_rows[#trace_rows + 1] = row
end
function M.trace_flush()
    if mp.get_opt("gor-stress-trace") ~= "true" then return end
    local directory = mp.get_opt("gor-stress-trace-dir")
    if not directory or directory == "" then return end
    local utils = require "mp.utils"
    local path = directory .. "/" .. mp.get_script_name() .. "-" .. tostring(os.time()) .. ".jsonl"
    local file, err = io.open(path, "a")
    -- Append preserves prior evidence if two flushes share a wall-clock second.
    if not file then mp.msg.warn("C trace flush unavailable: " .. tostring(err)); return end
    for _, row in ipairs(trace_rows) do file:write(utils.format_json(row), "\n") end
    file:write(utils.format_json({kind="flush", dropped=trace_dropped,
        source_binding="UNINTEGRATED_BASELINE_PENDING", ipc_ack="NOT_BOUND"}), "\n")
    file:close()
end
mp.register_event("shutdown", M.trace_flush)

-- Runtime disk policy: current + one previous, both byte-bounded.
function M.rotate_log(path, incoming, cap)
    local f = io.open(path, "rb")
    if not f then return true end
    local size = f:seek("end") or 0
    if size + incoming <= cap then f:close(); return true end
    f:seek("set", math.max(0, size - cap))
    local tail = f:read(cap) or ""; f:close()
    local prev = io.open(path .. ".prev", "wb")
    if not prev then return false end
    local ok = prev:write(tail); prev:close()
    if not ok then return false end
    f = io.open(path, "wb")
    if not f then return false end
    f:close(); return true
end
function M.append_log(path, line, cap)
    if export_on then return false end   -- export mode: no log writes
    cap = cap or 10 * 1024 * 1024
    line = line .. "\n"
    if #line > cap then line = line:sub(-cap) end
    local prior = io.open(path, "rb")
    local size = prior and prior:seek("end") or 0
    if prior then prior:close() end
    if size + #line > cap then return false end --195t: same basename/in-place cap, no rotation
    local f = io.open(path, "ab")
    if not f then return false end
    local ok = f:write(line); f:close(); return ok ~= nil
end

-- 199ds item 3 v6 (architect ruling 2026-11-25 via parent): real SHA-256 and the canonical
-- property serialization for the PhotonLook snapshot. The snapshot's renderIdentity must come
-- from real sources: these functions compute true SHA-256 over actual file bytes. Uses the bit
-- library when the runtime has one (mpv's LuaJIT), nibble-table arithmetic otherwise; both paths
-- compute the identical digest (test cross-checks against an independent SHA-256). A file that
-- cannot be read yields nil, and callers turn nil into a typed incompleteLook refusal; no
-- stand-in hashes.
do
    local floor = math.floor
    local MOD = 4294967296 -- 2^32
    local bxor, band, bnot
    local ok_bit, bit = pcall(require, "bit")
    if ok_bit and type(bit) == "table" and bit.bxor then
        bxor = function(a, b) return bit.bxor(a, b) % MOD end
        band = function(a, b) return bit.band(a, b) % MOD end
        bnot = function(a) return bit.bnot(a) % MOD end
    else
        local XOR16, AND16
        local function build_tables()
            XOR16, AND16 = {}, {}
            for a = 0, 15 do
                for b = 0, 15 do
                    local aa, bb = a, b
                    local rx, ra, pw = 0, 0, 1
                    for _ = 1, 4 do
                        local x1 = aa % 2; local x2 = bb % 2
                        if x1 ~= x2 then rx = rx + pw end
                        if x1 == 1 and x2 == 1 then ra = ra + pw end
                        aa = (aa - x1) / 2; bb = (bb - x2) / 2
                        pw = pw * 2
                    end
                    XOR16[a * 16 + b] = rx
                    AND16[a * 16 + b] = ra
                end
            end
        end
        bxor = function(a, b)
            if not XOR16 then build_tables() end
            local r, p = 0, 1
            for _ = 1, 8 do
                local an = a % 16; local bn = b % 16
                r = r + XOR16[an * 16 + bn] * p
                a = (a - an) / 16; b = (b - bn) / 16; p = p * 16
            end
            return r
        end
        band = function(a, b)
            if not XOR16 then build_tables() end
            local r, p = 0, 1
            for _ = 1, 8 do
                local an = a % 16; local bn = b % 16
                r = r + AND16[an * 16 + bn] * p
                a = (a - an) / 16; b = (b - bn) / 16; p = p * 16
            end
            return r
        end
        bnot = function(a) return (MOD - 1) - a end
    end
    local function rrot(x, n)
        local d = 2 ^ n
        local hi = floor(x / d)
        return (x - hi * d) * (MOD / d) + hi
    end
    local function shr(x, n) return floor(x / 2 ^ n) end
    local K = {
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    }
    local H_INIT = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
    local function compress(h, data, off)
        local w = {}
        local sbyte = string.byte
        for t = 0, 15 do
            local i = off + t * 4
            local b1, b2, b3, b4 = sbyte(data, i + 1, i + 4)
            w[t] = ((b1 * 256 + b2) * 256 + b3) * 256 + b4
        end
        for t = 16, 63 do
            local x = w[t - 15]
            local s0 = bxor(bxor(rrot(x, 7), rrot(x, 18)), shr(x, 3))
            local y = w[t - 2]
            local s1 = bxor(bxor(rrot(y, 17), rrot(y, 19)), shr(y, 10))
            w[t] = (w[t - 16] + s0 + w[t - 7] + s1) % MOD
        end
        local a, b, c, d, e, f, g, hh = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
        for t = 0, 63 do
            local S1 = bxor(bxor(rrot(e, 6), rrot(e, 11)), rrot(e, 25))
            local ch = bxor(band(e, f), band(bnot(e), g))
            local t1 = (hh + S1 + ch + K[t + 1] + w[t]) % MOD
            local S0 = bxor(bxor(rrot(a, 2), rrot(a, 13)), rrot(a, 22))
            local maj = bxor(bxor(band(a, b), band(a, c)), band(b, c))
            local t2 = (S0 + maj) % MOD
            hh = g; g = f; f = e; e = (d + t1) % MOD
            d = c; c = b; b = a; a = (t1 + t2) % MOD
        end
        h[1] = (h[1] + a) % MOD; h[2] = (h[2] + b) % MOD; h[3] = (h[3] + c) % MOD; h[4] = (h[4] + d) % MOD
        h[5] = (h[5] + e) % MOD; h[6] = (h[6] + f) % MOD; h[7] = (h[7] + g) % MOD; h[8] = (h[8] + hh) % MOD
    end
    -- Incremental hasher (199ds v6.3): chunked file hashing with one yield per chunk, so a
    -- capture never hashes a whole file with zero yields. Same padding as one-shot: chunk
    -- boundaries never change the digest.
    function M.sha256_stream()
        local h = { H_INIT[1], H_INIT[2], H_INIT[3], H_INIT[4], H_INIT[5], H_INIT[6], H_INIT[7], H_INIT[8] }
        local buf, len = "", 0
        local st = {}
        function st.update(data)
            if type(data) ~= "string" or #data == 0 then return end
            len = len + #data
            buf = buf .. data
            while #buf >= 64 do
                compress(h, buf, 0)
                buf = buf:sub(65)
            end
        end
        function st.final()
            local hi = floor(len * 8 / MOD)
            local lo = (len * 8) % MOD
            local lb = {}
            for i = 4, 1, -1 do lb[i] = string.char(hi % 256); hi = floor(hi / 256) end
            for i = 8, 5, -1 do lb[i] = string.char(lo % 256); lo = floor(lo / 256) end
            local zeros = (55 - len) % 64
            local data = buf .. "\128" .. string.rep("\0", zeros) .. table.concat(lb)
            for off = 0, #data / 64 - 1 do compress(h, data, off * 64) end
            local out = {}
            for i = 1, 8 do out[i] = string.format("%08x", h[i]) end
            return table.concat(out)
        end
        return st
    end
    function M.sha256_hex(bytes)
        if type(bytes) ~= "string" then return nil end
        local st = M.sha256_stream()
        st.update(bytes)
        return st.final()
    end
    -- Per-session cache: script bytes cannot legitimately change mid-session; drift detection
    -- across sessions is the build's side. Keyed by path+size so a size change rehashes.
    local sha_cache = {}
    function M.sha256_file_cache_get(path, size) return sha_cache[path .. ":" .. size] end
    function M.sha256_file_cache_put(path, size, hex) sha_cache[path .. ":" .. size] = hex end
    function M.sha256_file(path)
        if type(path) ~= "string" then return nil end
        local f = io.open(path, "rb")
        if not f then return nil end
        local bytes = f:read("*a"); f:close()
        if not bytes then return nil end
        local key = path .. ":" .. #bytes
        local hit = sha_cache[key]
        if hit then return hit end
        local h = M.sha256_hex(bytes)
        if h then sha_cache[key] = h end
        return h
    end
end

-- Canonical value->string serialization for snapshot properties and script controls (architect
-- ruling: defined per type, roundtrip-tested; tostring(table) is not accepted):
--   nil                -> "" (unset; also every unavailable/failed capture)
--   boolean            -> "true" / "false"
--   integer number     -> %d; other numbers -> %.17g (roundtrip-safe for doubles)
--   string             -> the string itself
--   empty container    -> "" (unset-equivalent: nothing to bake)
--   array (non-empty)  -> compact JSON array, elements JSON-encoded
--   map (non-empty)    -> compact JSON object, keys sorted bytewise (byte-stable output)
-- Any other type -> nil (caller treats as a failed capture).
do
    local floor = math.floor
    local function esc(s)
        return '"' .. s:gsub('[%c"\\]', function(c) return string.format('\\u%04x', string.byte(c)) end) .. '"'
    end
    local function num(v)
        if v == floor(v) and math.abs(v) < 9007199254740992 then return string.format("%d", v) end
        return string.format("%.17g", v)
    end
    local json_enc
    json_enc = function(v)
        local tv = type(v)
        if tv == "nil" then return "null" end
        if tv == "boolean" then return tostring(v) end
        if tv == "number" then return num(v) end
        if tv == "string" then return esc(v) end
        if tv == "table" then
            if #v > 0 then
                local parts = {}
                for i = 1, #v do parts[i] = json_enc(v[i]) end
                return "[" .. table.concat(parts, ",") .. "]"
            end
            -- map keys are strings in every snapshot use (glsl-shader-opts, look, control maps)
            local keys = {}
            for k in pairs(v) do keys[#keys + 1] = tostring(k) end
            table.sort(keys)
            local parts = {}
            for i = 1, #keys do parts[i] = esc(keys[i]) .. ":" .. json_enc(v[keys[i]]) end
            return "{" .. table.concat(parts, ",") .. "}"
        end
        return "null"
    end
    -- M.json_enc: deterministic compact JSON (sorted object keys) for the wire envelope; mpv's
    -- utils.format_json encodes empty tables as arrays, which would corrupt the look shape.
    M.json_enc = json_enc
    function M.canonical_prop_string(v)
        if v == nil then return "" end
        local tv = type(v)
        if tv == "boolean" then return tostring(v) end
        if tv == "number" then return num(v) end
        if tv == "string" then return v end
        if tv == "table" then
            if next(v) == nil then return "" end
            return json_enc(v)
        end
        return nil
    end
end

-- 199ds item 3 v6.2 (slice B): per-script user-control publication for the look snapshot. Each
-- render-stack script publishes its user-facing control state on change (from its central
-- HUD-publish function, which every mutation path already calls) and on its 1Hz tick; the
-- snapshot handler reads user-data/photon-<name>/controls. Every published map is stamped:
-- _script (producer identity), _rev (producer revision, monotonic per script instance; the
-- snapshot re-reads it after hashing as an observation barrier against mid-capture changes),
-- _load_gen (this instance's own file-loaded count, so a map published for an old file can
-- never be mixed into the current capture). An active script with NO published map is a typed
-- incompleteLook refusal on the snapshot side, not an empty success.
local pub = { rev = 0 }
function M.publish_controls(script_name, controls)
    if type(script_name) ~= "string" or type(controls) ~= "table" then return end
    pub.rev = pub.rev + 1
    controls._script = script_name
    controls._rev = pub.rev
    -- Shared document generation (v6.3 review): photon.lua, the snapshot owner, is the single
    -- writer of user-data/photon/source-generation, bumped on every confirmed file-loaded. A
    -- per-instance counter can miss its first event when registered lazily and resets to 0 on
    -- a late script reload while the document goes on, so no pair of private counters can
    -- prove they count the same document. Absent property (before the first load) reads as 0,
    -- which is also photon's initial DOC.gen. A script that just reloaded publishes its
    -- current view; the snapshot refuses while any stamp is stale and heals on re-publish.
    -- A19: numeric user-data via the native surface, parsed as number-or-numeric-string;
    -- never the quoted string getter's tostring. A corrupt node type stamps 0, which the
    -- snapshot's generation comparison refuses as stale.
    local sg = (function()
        local ok, v = pcall(mp.get_property_native, "user-data/photon/source-generation")
        if not ok or v == nil then return 0 end
        if type(v) == "number" then return v == v and math.floor(v) or 0 end
        if type(v) == "string" then return tonumber(v) or 0 end
        return 0
    end)()
    controls._load_gen = sg
    controls._instance = mp.get_script_name()
    pcall(mp.set_property_native, "user-data/" .. script_name .. "/controls", controls)
end

return M
