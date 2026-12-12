local R = require "rsmm"

-- Test for #608: reads the Energy gauge through R.entity.part (feat/r-entity-part)
-- every 0.25 s on the main thread and logs each change. Max should read 30;
-- Current should start at 0, rise on gain hits and fall on Power's cost.
-- It also draws the value with R.ui.hud.gauge (feat/r-ui-gauge). The texture
-- path tests Resource_LookupByPath; when it misses, the gauge borrows a HUD
-- gauge's textures and the loader log says so.
local NAMES = { "Energy Current", "Energy Max" }
local poll
local last, logged_nil = {}, {}
local gauge

local function ensure_gauge()
    if gauge or not (R.ui.hud and R.ui.hud.available()) then return gauge end
    local why
    gauge, why = R.ui.hud.gauge{
        widget = "BLOOD_GAUGE",  -- the cooked life bar's gauge; its own colors
        show_value = true,
    }
    R.log("[gauge-test] R.ui.hud.gauge: " .. (gauge and "created" or tostring(why)))
    return gauge
end

local function stop()
    if poll then R.schedule.cancel(poll); poll = nil end
end

local function start()
    stop()
    last, logged_nil = {}, {}
    local t0 = os.clock()
    poll = R.schedule.every_main(0.25, function()
        if not R.entity.part then
            R.log("[gauge-test] R.entity.part missing: SDK is not feat/r-entity-part")
            stop()
            return
        end
        for _, name in ipairs(NAMES) do
            local v = R.entity.part(name)
            if v ~= last[name] or last[name] == nil and not logged_nil[name] then
                if v == nil then logged_nil[name] = true end
                R.log(string.format("[gauge-test] t=%.2f %s = %s", os.clock() - t0, name,
                    v and string.format("%.4g", v) or "nil"))
                last[name] = v
            end
        end
        local g = ensure_gauge()
        local cur, max = last["Energy Current"], last["Energy Max"]
        if g and cur and max then g:set(cur, max) end
    end)
end

R.on("gameplay:MAP_GENERATION_DONE", start)
R.on("run:end", stop)
start()
