-- Written by `rsmm agent arena`. A key (unbound until you set it in
-- Settings > Controls) drops a training dummy three metres from the hero.
local R = require "rsmm"
local DUMMY = "Enemies\\Scarecrows\\RSMM_Dummy.entity.ot"
local K = R.input.keybinds
local key, why = K.add{ id = "SpawnDummy", label = "Spawn training dummy" }
if not key then
    R.log("[rsmm-test-arena] no spawn key: " .. tostring(why))
    return
end
K.on_press(key, function()
    local ok, err = R.spawn.named(DUMMY, { offset = { 3, 0, 0 } })
    if not ok then R.log("[rsmm-test-arena] spawn refused: " .. tostring(err)) end
end)
