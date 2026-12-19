-- lua-harness.lua: run photon-hud.lua under a stub mp and drive the golden vectors.
-- Lua 5.1 / LuaJIT (mpv's embedded engine). No mpv, no display.
--
-- HUD_DIR (env) must hold photon-hud.lua and photon-common.lua of the revision
-- under test. The driver script that follows this file calls H.* for each step.
-- The HUD's own print("gor-osd:" .. text) is the output being compared.

local captured_osd = {}
local warnings = {}
local handlers, keys, events, observers = {}, {}, {}, {}
local timers = {}
local props = {}
local now = 0

local function new_timer(iv, fn)
    local t = { interval = iv, fn = fn, alive = true }
    function t:kill() self.alive = false end
    timers[#timers + 1] = t
    return t
end

local mpstub = {}
mpstub.get_opt = function(k) return nil end
mpstub.get_script_name = function() return "photon-hud" end
mpstub.get_script_directory = function() return "." end
mpstub.get_time = function() return now end
mpstub.msg = {
    info = function(...) end,
    warn = function(s) warnings[#warnings + 1] = tostring(s) end,
    error = function(s) warnings[#warnings + 1] = "ERROR " .. tostring(s) end,
    verbose = function(...) end,
}
mpstub.register_script_message = function(name, fn) handlers[name] = fn end
mpstub.add_key_binding = function(key, name, fn) keys[name or key] = fn end
mpstub.add_periodic_timer = function(iv, fn) return new_timer(iv, fn) end
mpstub.add_timeout = function(iv, fn) return new_timer(iv, fn) end
-- A script may register several handlers for one event (photon-hud.lua has two
-- for file-loaded). Keeping only the last one silently dropped the handler that
-- asks for the grain row set, so the harness could never see it.
mpstub.register_event = function(ev, fn)
    events[ev] = events[ev] or {}
    events[ev][#events[ev] + 1] = fn
end
mpstub.observe_property = function(name, kind, fn) observers[name] = fn end
mpstub.get_property = function(n) return props[n] end
mpstub.get_property_native = function(n) return props[n] end
mpstub.get_property_number = function(n) return tonumber(props[n]) end
mpstub.get_property_bool = function(n, d)
    local v = props[n]
    if v == nil then return d end
    return v == true or v == "true"
end
-- Outgoing commands are the only observable effect of some fixes (the HUD asks
-- for state instead of printing anything). Record them instead of dropping them.
local sent = {}
mpstub.commandv = function(...) sent[#sent + 1] = { n = select("#", ...), ... } end
mpstub.utils = { readdir = function() return nil end, join_path = function(a, b) return a .. "/" .. b end }
mp = setmetatable(mpstub, { __index = function() return function() return nil end end })

-- The HUD writes print("gor-osd:" .. escaped); everything else is noise here.
local realprint = print
print = function(...)
    local n = select("#", ...)
    local s = tostring((...))
    if n >= 1 and s:sub(1, 8) == "gor-osd:" then
        captured_osd[#captured_osd + 1] = s:sub(9)
        return
    end
    realprint(...)
end

local hud_dir = os.getenv("HUD_DIR") or "."
package.path = hud_dir .. "/?.lua;" .. package.path
dofile(hud_dir .. "/photon-hud.lua")

H = {}
function H.setnow(us) now = us / 1000000 end
function H.setprop(name, value) props[name] = value end
function H.clearprop(name) props[name] = nil end
function H.msg(name, args)
    local fn = handlers[name]
    if not fn then error("no handler for " .. name) end
    fn(unpack(args))
end
function H.key(name)
    local fn = keys[name]
    if not fn then error("no key binding " .. name) end
    fn()
end
function H.event(name)
    local list = events[name]
    if not list or #list == 0 then error("no event " .. name) end
    for _, fn in ipairs(list) do fn() end
end
function H.sent() return sent end
function H.observe(name, value)
    local fn = observers[name]
    if fn then fn(name, value) end
end
function H.draw()
    for i = #timers, 1, -1 do
        if timers[i].alive then timers[i].fn(); return end
    end
end
function H.foldtick()
    for i = #timers, 1, -1 do
        if timers[i].alive and timers[i].interval == 0.04 then timers[i].fn(); return end
    end
end
function H.take() return captured_osd[#captured_osd] or "" end
function H.warnings() return table.concat(warnings, "\n") end
