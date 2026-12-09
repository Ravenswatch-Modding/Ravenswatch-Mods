-- playtest-hero — SDK reference: https://docs.rsmm.me/guides/modding/

local R = require "rsmm"
R.health.checkpoint("per_mod:playtest-hero")

R.on("ready", function()
    R.log("[playtest-hero] loaded")
end)
