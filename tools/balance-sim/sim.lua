-- Drives the real init.lua through simulated fights. ROOT is set by sim.py.
-- Assumed: 60 s fights with a takedown every 4 s and a hit taken every 5 s; automatic fire is 9
-- hits a second for 3.3 s, then 2 s to reload. "Your fight" is rebuilt from the counts of the
-- traced fight on 2.51 (8 hits and 12 costly hits taken in 34 s), spread evenly.
local ffi = require("ffi")
local stub = require("tests/imgui_stub")

local HERO, GANGER = "hero", "ganger"
local GUN = 3

local function hookInto(hooks)
    return function(class, name, callback)
        hooks[class] = hooks[class] or {}
        hooks[class][name] = callback
    end
end

local function loadMod()
    local game = { events = {}, before = {}, after = {}, around = {} }
    package.loaded["cet-kit/GameHUD"] = {
        Initialize = function() end, ShowWarning = function() end, ShowMessage = function() end,
    }
    package.loaded["cet-kit/GameUI"] = { Observe = function() end, IsScanner = function() return false end }
    for _, name in ipairs({ "quest_tracker", "enemies", "hits", "hit_log", "meter" }) do package.loaded[name] = nil end
    registerForEvent = function(name, callback) game.events[name] = callback end
    Observe, ObserveAfter = hookInto(game.before), hookInto(game.after)
    io.open = function() return { write = function() end, close = function() end } end
    gamedataAttackType = { Effect = 2, PressureWave = 8 }
    hitFlag = setmetatable({}, { __index = function(_, name) return name end })
    entEntity = { GetEntityID = function(entity) return { hash = ffi.new("uint64_t", entity.id) } end }
    gamedataNPCHighLevelState = { Alerted = "alerted", Combat = "combat", Relaxed = "relaxed" }
    local hero = { kind = HERO, id = 1, GetNPCsAroundObject = function() return game.around end }
    Game = { GetPlayer = function() return hero end }
    GetDisplayResolution = function() return 3440, 1440 end
    inkWidgetRef = { Get = function(ref) return ref.widget end }
    print = function() end
    ImGui = stub.new()
    ImGuiWindowFlags, ImGuiCond = stub.windowFlags, stub.cond
    game.mod = assert(loadfile(ROOT .. "/init.lua"))()
    game.events.onInit()
    return game
end

local function entity(kind, id)
    return {
        kind = kind, id = id or (kind == HERO and 1 or 2),
        IsPuppet = function() return true end,
        IsPlayer = function() return kind == HERO end,
        IsDead = function() return false end,
        IsVendor = function() return false end,
        IsCrowd = function() return false end,
        IsHostile = function() return true end,
        IsBoss = function() return false end,
        IsIncapacitated = function() return false end,
    }
end

local function attack(by, flags, weapon)
    local set = {}
    for _, flag in ipairs(flags or {}) do set[flag] = true end
    return { attackData = {
        GetAttackType = function() return GUN end,
        GetInstigator = function() return entity(by) end,
        HasFlag = function(_, flag) return set[flag] == true end,
        WasBlocked = function() return false end,
        WasDeflectedAny = function() return false end,
        GetWeapon = function() return weapon and { id = weapon } or nil end,
    } }
end

local function land(game, target, event)
    local name = "DamagePipelineFinalized"
    if game.before.ScriptedPuppet and game.before.ScriptedPuppet[name] then game.before.ScriptedPuppet[name](target, event) end
    game.after.ScriptedPuppet[name](target, event)
end

local ranks = { "D", "C", "B", "A", "S", "SS", "SSS" }

-- shots: list of { t, headshot, weapon }. Takedowns every `every` s, hits taken every `taken` s.
local function run(length, shots, takedownEvery, takenEvery, takenTimes)
    local game = loadMod()
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    local dt, t, nextShot, victim = 1 / 60, 0, 1, 100
    local nextTakedown, nextTaken = takedownEvery or math.huge, takenEvery or math.huge
    local takenIdx = 1
    local peak, sss = -1, nil
    while t < length do
        while shots[nextShot] and shots[nextShot][1] <= t do
            local s = shots[nextShot]
            land(game, entity(GANGER, 50), attack(HERO, s[2] and { "Headshot" } or {}, s[3]))
            nextShot = nextShot + 1
        end
        if t >= nextTakedown then
            victim = victim + 1
            game.before.ScriptedPuppet.RewardKiller(entity(GANGER, victim), entity(HERO), 1, false)
            nextTakedown = nextTakedown + takedownEvery
        end
        if takenTimes then
            while takenTimes[takenIdx] and takenTimes[takenIdx] <= t do
                land(game, entity(HERO), attack(GANGER))
                takenIdx = takenIdx + 1
            end
        elseif t >= nextTaken then
            land(game, entity(HERO), attack(GANGER))
            nextTaken = nextTaken + takenEvery
        end
        game.events.onUpdate(dt)
        t = t + dt
        local standing = game.mod.styleRank.rank * 100 + game.mod.styleRankPercentage
        if standing > peak then peak = standing end
        if game.mod.styleRank.rank == 6 and not sss then sss = t end
    end
    local rank = math.floor(peak / 100)
    if sss then return ("SSS after %d s"):format(math.floor(sss + 0.5)) end
    return ("%s, %d%%"):format(ranks[rank + 1], math.floor(peak % 100))
end

local function every(gap, length, headshot, weapons, switchAfter)
    local shots, n = {}, 0
    for t = gap, length, gap do
        n = n + 1
        local w = weapons[math.floor((n - 1) / (switchAfter or math.huge)) % #weapons + 1]
        table.insert(shots, { t, headshot, w })
    end
    return shots
end

local function auto(length, weapons, switchEachMag)
    local shots, t, mag = {}, 0.1, 0
    while t < length do
        local w = weapons[(switchEachMag and mag or 0) % #weapons + 1]
        local stop = t + 3.3
        while t < stop and t < length do table.insert(shots, { t, false, w }); t = t + 1 / 9 end
        t = t + 2
        mag = mag + 1
    end
    return shots
end

local function yourFight(takedowns)
    -- 34 s, 8 hits, 12 hits taken that cost health; spread evenly (approximation).
    local shots, taken = {}, {}
    for i = 1, 8 do table.insert(shots, { i * 4.25 - 2, false, 7 }) end
    for i = 1, 12 do table.insert(taken, i * 2.8 - 1) end
    return run(34, shots, takedowns and 8.5 or nil, nil, taken)
end

local rows = {
    { "Your fight, half the hits taking someone down (approx.)", function() return yourFight(true) end },
    { "Your fight, no takedowns (approx.)", function() return yourFight(false) end },
    { "Headshot every second, one weapon", function() return run(60, every(1, 60, true, { 7 }), 4, 5) end },
    { "Headshot every second, switching every 5", function() return run(60, every(1, 60, true, { 7, 8 }, 5), 4, 5) end },
    { "Headshot every 2 s, one weapon", function() return run(60, every(2, 60, true, { 7 }), 4, 5) end },
    { "Headshot every 3 s, one weapon", function() return run(60, every(3, 60, true, { 7 }), 4, 5) end },
    { "Body shot every second, one weapon", function() return run(60, every(1, 60, false, { 7 }), 4, 5) end },
    { "Body shot every second, switching every 5", function() return run(60, every(1, 60, false, { 7, 8 }, 5), 4, 5) end },
    { "Automatic fire, one weapon", function() return run(60, auto(60, { 7 }), 4, 5) end },
    { "Automatic fire, switching each magazine", function() return run(60, auto(60, { 7, 8 }, true), 4, 5) end },
    { "A takedown every 3 s, no shots, never hit", function() return run(60, {}, 3, nil) end },
}

local out = {}
for _, row in ipairs(rows) do table.insert(out, ("%-58s %s"):format(row[1], row[2]())) end
return table.concat(out, "\n")
