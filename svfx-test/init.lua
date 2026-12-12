-- S/VFX test (#680) v0.2: a HUD label on its own (R.ui.hud.label).
local R = require "rsmm"
local label, why = R.ui.hud.label{ x = 60, y = 240, color = "#ffcc33" }
if not label then
    R.log("svfx-test: no HUD label: " .. tostring(why))
    return
end
local n = 0
R.schedule.every_main(1.0, function()
    n = n + 1
    label:set("S/VFX label " .. n)
end)
