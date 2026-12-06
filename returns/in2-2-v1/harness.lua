-- Execute vr180-look.lua under an mp stub and dump the built shader sources.
package.path = "/tmp/bridge-new/src/gor@5b41d868/Resources/vendor/mpv/scripts/?.lua;" .. package.path
local function noop() end
local msg = setmetatable({}, {__index = function() return function(...) end end})
mp = {
  get_opt = function(name) return nil end,
  get_script_directory = function() return "/tmp/bridge-new/src/gor@5b41d868/Resources/vendor/mpv/scripts" end,
  get_script_name = function() return "vr180-look" end,
  msg = msg,
  get_property = function(name, def) return def end,
  get_property_native = function(name, def) return def end,
  get_property_bool = function(name, def) return def end,
  get_property_number = function(name, def) return def end,
  get_property_osd = function(name, def) return def or "" end,
  set_property = noop, set_property_native = noop, set_property_bool = noop,
  set_property_number = noop, set_property_osd = noop,
  command = noop, commandv = noop,
  command_native = function() return {} end,
  command_native_async = function() return 0 end,
  observe_property = noop, unobserve_property = noop,
  register_event = noop, unregister_event = noop,
  register_script_message = noop,
  register_idle = noop, add_key_binding = noop,
  add_periodic_timer = noop, add_timeout = noop, add_forced_key_binding = noop,
  osd_message = noop, get_time = function() return 0 end,
  create_osd_overlay = function() return {update=noop, remove=noop, data="" } end,
  utils = setmetatable({
    join_path = function(a,b) return a .. "/" .. b end,
    file_info = function(p) return nil end,
    readdir = function(p) return {} end,
    split_path = function(p) return p, "" end,
    getcwd = function() return "/tmp/bridge-new/src/gor@5b41d868/Resources/vendor/mpv/scripts" end,
  }, {__index = function() return noop end}),
  input = setmetatable({}, {__index = function() return noop end}),
}
setmetatable(mp, {__index = function() return noop end})
dofile("/tmp/work/in2-2/vr180-look-dump.lua")
