-- S/VFX test (#680) v0.3: two HUD pieces made here in init.lua, before the HUD
-- exists. Text on its own (bar = false) and an ordinary bar below it.
local R = require "rsmm"
local label, label_why = R.ui.hud.gauge{ bar = false, x = 60, y = 240, color = "#ffcc33" }
R.log("svfx-test: text gauge " .. (label and "made" or "refused: " .. tostring(label_why)))
local bar, bar_why = R.ui.hud.gauge{ x = 60, y = 280, w = 300, h = 20, color = "#3399ff" }
R.log("svfx-test: bar gauge " .. (bar and "made" or "refused: " .. tostring(bar_why)))

local n = 0
R.schedule.every_main(1.0, function()
    n = n + 1
    local step = n % 11
    if bar then bar:set(step, 10) end
    if label then
        -- each form `set` takes: text, a number, cur and max
        if n % 3 == 1 then label:set("S/VFX label " .. n)
        elseif n % 3 == 2 then label:set(n)
        else label:set(step, 10) end
    end
end)
