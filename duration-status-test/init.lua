-- TESTING ONLY (#523): measures whether a status put on AFTER a button's clip
-- has ended still takes effect. Read the results with:
--
--     ./rsmm exp duration-status-test      one verdict per press
--     ./rsmm log --grep "[dst]"            every hit, per enemy
--
-- The signal is damage, which the engine reports exactly: Vulnerable makes
-- an enemy take 25% more. Every test button hits the same enemies several
-- times, so for each enemy each later hit is divided by its first hit:
--     x1.00  plain            x1.25  Vulnerable was on
--     anything else (a crit, a killing blow capped at the HP left) is ignored.
-- R.damage names the button of each hit (each frame button's damage counts
-- as its own ability), so presses of different buttons never mix.
--
-- Slots are seconds after the button's FIRST hit (that hit lands 0.30 s after
-- the press, after the 0.2 s clip has already ended):
--   POWER   0 (Vulnerable), .30, .60, .90   -> later slots x1.25  (the fix)
--   SPECIAL 0 (Vulnerable), .30             -> slot 2 x1.00       (control:
--           no duration, the button ends with its clip, the status never goes on)
--   DEFENSE 0, .70 (Vulnerable), .95        -> slot 3 x1.25 (status at 1.0 s)

local R = require "rsmm"
local TAG = "[dst]"
local PLAN = {
    power   = { slots = { 0, 0.30, 0.60, 0.90 }, expect = { [2] = 1.25, [3] = 1.25, [4] = 1.25 } },
    special = { slots = { 0, 0.30 },             expect = { [2] = 1.00 } },
    defense = { slots = { 0, 0.70, 0.95 },       expect = { [3] = 1.25 }, observe = { [2] = true } },
}
local WINDOW = 1.6          -- seconds after the first hit before a press is scored
local SPACING = 4.5         -- Vulnerable lasts 4 s: a press closer than this is skipped
local TOL = 0.06

R.damage.enable { window = 10 }

local open, n_press, last_start = {}, {}, nil

local function now() return os.clock() end

local function slot_of(plan, rel)
    for i, s in ipairs(plan.slots) do
        if math.abs(rel - s) <= 0.1 then return i end
    end
end

local function class(r)
    if math.abs(r - 1.00) <= TOL then return 1.00 end
    if math.abs(r - 1.25) <= TOL then return 1.25 end
end

local function score(kind, c)
    open[kind] = nil
    n_press[kind] = (n_press[kind] or 0) + 1
    local id = string.format("%s_%d", kind, n_press[kind])
    local plan = PLAN[kind]
    R.exp.case(id, kind .. ": does a status put on after the clip ended take effect?")

    if c.too_soon then
        R.exp.verdict(id, false, string.format("RETRY: pressed %.1f s after the last press "
            .. "(wait 5 s, Vulnerable lasts 4 s)", c.too_soon))
        return
    end

    -- per slot: how many enemies came out x1.00, x1.25, or other
    local tally = {}
    for i in pairs(plan.slots) do tally[i] = { [1.00] = 0, [1.25] = 0, other = 0 } end
    local enemies = 0
    for target, by_slot in pairs(c.targets) do
        local base = by_slot[1]
        if base and not base.killed and base.amount > 0 then
            enemies = enemies + 1
            local row = {}
            for i = 2, #plan.slots do
                local h = by_slot[i]
                if h then
                    local r = h.amount / base.amount
                    local k = (not h.killed) and class(r) or nil
                    local t = tally[i]
                    if k then t[k] = t[k] + 1 else t.other = t.other + 1 end
                    row[#row + 1] = string.format("s%d x%.2f%s", i, r, h.killed and " (kill)" or "")
                end
            end
            R.log(TAG, id, "enemy", target, string.format("base %.1f", base.amount),
                  table.concat(row, "  "))
        end
    end

    local fails, reasons, measured = 0, {}, 0
    for i = 2, #plan.slots do
        local t = tally[i]
        local txt = string.format("x1.00 on %d, x1.25 on %d, other %d", t[1.00], t[1.25], t.other)
        R.exp.observe(id, "slot" .. i, txt)
        local want = plan.expect[i]
        if want then
            local good, bad = t[want], t[want == 1.25 and 1.00 or 1.25]
            if good + bad > 0 then
                measured = measured + 1
                if bad >= good then
                    fails = fails + 1
                    reasons[#reasons + 1] = string.format("slot %d expected x%.2f (%s)", i, want, txt)
                end
            end
        end
    end
    R.exp.observe(id, "enemies_measured", enemies)
    R.exp.observe(id, "hits", #c.hits)

    if measured == 0 then
        R.exp.verdict(id, false, "RETRY: no enemy was hit by both the first and a later hit "
            .. "(stand among 2+ enemies)")
    elseif fails > 0 then
        R.exp.verdict(id, false, table.concat(reasons, "; "))
    else
        R.exp.verdict(id, true, string.format("every measured slot as expected on %d enemies",
                                              enemies))
    end
end

R.damage.on(function(hit)
    if hit.kind ~= "dealt" or not hit.is_local or hit.is_enemy == false then return end
    local kind = hit.damage_kind
    local plan = PLAN[kind]
    if not plan then return end
    local t = now()
    local c = open[kind]
    if not c then
        c = { t0 = t, hits = {}, targets = {} }
        if last_start and t - last_start < SPACING then c.too_soon = t - last_start end
        last_start = t
        open[kind] = c
        R.schedule.after_main(WINDOW, function() score(kind, c) end)
    end
    local rel = t - c.t0
    local i = slot_of(plan, rel)
    local target = tostring(hit.target)
    c.hits[#c.hits + 1] = rel
    R.log(TAG, kind, "hit", string.format("%+.2f", rel), "slot", tostring(i), "amount",
          tostring(hit.amount), "target", target, hit.killed and "KILLED" or "")
    if i then
        c.targets[target] = c.targets[target] or {}
        c.targets[target][i] = c.targets[target][i] or { amount = hit.amount, killed = hit.killed }
    end
end)

R.log(TAG, "recorder ready: press POWER, SPECIAL and DEFENSE among enemies, 5+ s apart")
