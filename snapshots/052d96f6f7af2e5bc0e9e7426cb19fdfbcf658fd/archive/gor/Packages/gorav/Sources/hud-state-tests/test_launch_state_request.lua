-- Does the HUD ask for the grain row set when a file opens?
--
-- The owner's report: the grain row is missing at launch and only appears after
-- a grain toggle. The fix sends photon-grain-hud-state-request from the
-- file-loaded handler. That request is the only observable effect of the fix,
-- and lua-harness.lua swallowed it (commandv was a no-op), so nothing could
-- prove the fix. This test records commandv and counts the request.
--
-- Named checks carry the rule item; exit 0 only when all pass.
os.exit = os.exit
local HUD = os.getenv("HUD_DIR") or "."
package.path = HUD .. "/?.lua;" .. package.path

local checks, fails = 0, {}
local function check(name, got, want)
    checks = checks + 1
    if got ~= want then fails[#fails + 1] = string.format("%s: got %s, wanted %s", name, tostring(got), tostring(want)) end
end

-- The subject of this test lives in another repo (goreda/instinct); the harness
-- and the golden live here. Without a pin, pointing HUD_DIR at some other build
-- makes the test pass on a stranger. rc 2 means "the fixture is not the pinned
-- file", which is a different failure from rc 1 ("the script is wrong"): one is a
-- stale checkout, the other is a defect, and confusing them costs a day.
local function read_fixture()
    local here = arg and arg[0] and arg[0]:match("^(.*)/[^/]*$") or "."
    local f = io.open(here .. "/hud-fixture.json", "r")
    if not f then return nil, "hud-fixture.json not found next to the test" end
    local body = f:read("*a")
    f:close()
    local pin = {}
    for k, v in body:gmatch('"([%w_]+)"%s*:%s*"?([^",%s]+)"?') do pin[k] = v end
    return pin
end

local function sha256_of(path)
    for _, cmd in ipairs({ "sha256sum ", "shasum -a 256 " }) do
        local p = io.popen(cmd .. string.format("%q", path) .. " 2>/dev/null")
        if p then
            local out = p:read("*a") or ""
            p:close()
            local hex = out:match("^(%x+)")
            if hex and #hex == 64 then return hex end
        end
    end
    return nil
end

local function verify_fixture(dir)
    local pin = read_fixture()
    if not pin then return false, "fixture pin unreadable" end
    local path = dir .. "/" .. (pin.subject or "photon-hud.lua")
    local f = io.open(path, "rb")
    if not f then return false, "fixture missing: " .. path end
    local body = f:read("*a")
    f:close()
    local lines = 0
    for _ in body:gmatch("\n") do lines = lines + 1 end
    local hex = sha256_of(path)
    if not hex then return false, "cannot hash the fixture (no sha256sum/shasum)" end
    if pin.sha256 and hex ~= pin.sha256 then
        return false, string.format("fixture pin does not match: have %s, want %s", hex:sub(1, 20), pin.sha256:sub(1, 20))
    end
    if pin.lines and tonumber(pin.lines) ~= lines then
        return false, string.format("fixture line count differs: have %d, want %s", lines, pin.lines)
    end
    return true
end

local ok_fixture, why = verify_fixture(HUD)
if not ok_fixture then
    print("FIXTURE PIN FAILED: " .. tostring(why))
    os.exit(2)
end

dofile("lua-harness.lua")

local function count_request()
    local n = 0
    for _, c in ipairs(H.sent()) do
        if c.n >= 2 and c[1] == "script-message" and c[2] == "photon-grain-hud-state-request" then n = n + 1 end
    end
    return n
end

-- Nothing has opened yet: the script must not have asked on its own.
check("no grain-state request before any file opens", count_request(), 0)

H.event("file-loaded")
check("file-loaded asks for the grain row set exactly once", count_request(), 1)

-- A second file must ask again: the row set is per-process state and the HUD
-- rebuilds it on every open.
H.event("file-loaded")
check("a second file-loaded asks again", count_request(), 2)

-- The request must be a plain script-message, not some other channel: a consumer
-- that listens on script-message never sees anything else.
local shapes = {}
for _, c in ipairs(H.sent()) do
    if c[2] == "photon-grain-hud-state-request" then shapes[#shapes + 1] = c.n end
end
check("request carries exactly two arguments", #shapes > 0 and shapes[1] == 2 or false, true)

print(string.format("%d checks, %d failed (launch grain-state request)", checks, #fails))
for _, f in ipairs(fails) do print("  FAIL " .. f) end
os.exit(#fails == 0 and 0 or 1)
