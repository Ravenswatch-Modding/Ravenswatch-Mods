-- Dev Boost: configurable local testing skeleton (move speed, attack power,
-- start level, cooldown reset, starting Dream Shards, and starting items).
local R = require "rsmm"

if not (R.stat and R.stat.enable_writes and R.stat.modify and R.on) then
    R.log("[dev-boost] needs a newer loader (no R.stat.modify)")
    return
end

R.stat.enable_writes()

local function cfg(key, fallback)
    if R.config and R.config.get then
        return R.config.get(key, fallback)
    end
    return fallback
end

-- Add future R.stat.modify boosts here as { key = "<stat>", default = <num> }.
local STAT_FIELDS = {
    { key = "move_speed",   default = 2.0 },
    { key = "attack_power", default = 0.0 },
}

local done = {}

R.on("*", function(ev)
    if not (ev and ev.source == "gameplay") then return end

    for _, s in ipairs(STAT_FIELDS) do
        local amount = cfg(s.key, s.default)
        if type(amount) == "number" and amount > 0 and not done[s.key] then
            -- Latch before the call: our own dispatch re-enters this handler.
            done[s.key] = true
            if not R.stat.modify(s.key, amount) then done[s.key] = false end
        end
    end

    local start_level = cfg("start_level", 5)
    if R.xp and R.xp.set_level and type(start_level) == "number" and start_level > 1 and not done.level then
        local lvl = R.xp.level()
        if lvl and lvl >= start_level then
            done.level = true
        elseif lvl then
            done.level = true
            if not R.xp.set_level(math.floor(start_level)) then done.level = false end
        end
    end

    if R.give and R.give.ready and R.give.ready() and R.schedule and R.schedule.next_main then
        local shards = cfg("starting_shards", 0)
        if R.shards and R.shards.gain and type(shards) == "number" and shards >= 1 and not done.shards then
            done.shards = true
            R.schedule.next_main(function()
                if not R.shards.gain(math.floor(shards)) then done.shards = false end
            end)
        end

        local items = cfg("starting_items", {})
        if R.give.by_name and type(items) == "table" and #items > 0 and not done.items then
            done.items = true
            R.schedule.next_main(function()
                local all_ok = true
                for _, id in ipairs(items) do
                    if type(id) == "string" and id ~= "" then
                        if not R.give.by_name(id) then all_ok = false end
                    end
                end
                if not all_ok then done.items = false end
            end)
        end
    end
end)

-- A new run spawns a new hero without the modifiers or granted resources.
for _, boundary in ipairs({ "run:start", "run:end", "menu:enter" }) do
    R.on(boundary, function() done = {} end)
end

if R.ability and R.schedule and R.schedule.every_main then
    R.schedule.every_main(0.25, function()
        if cfg("no_cooldowns", false) and R.ability.ready() then
            R.ability.reset_cooldown()
        end
    end)
end
