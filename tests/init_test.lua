-- Loads the real init.lua with the game stubbed, then fires the hooks it registered.

local ffi = require("ffi")
local stub = require("tests/imgui_stub")

local root = package.path:match("^(.*)/%?%.lua")
local tests = {}

local HERO, GANGER = "hero", "ganger"
local GUN, PRESSURE_WAVE, EFFECT = 3, 8, 2
local HERO_ID = 1

-- A scripted static is observed by its full name: the name, then its parameters' types.
local HEAL_ITEM = "UseHealCharge;GameObjectItemID"
local USE_ITEM = "UseItem;GameObjectItemID"

-- Keeps hooks by class and function, as the game does.
local function hookInto(hooks)
    return function(class, name, callback)
        hooks[class] = hooks[class] or {}
        assert(hooks[class][name] == nil, "hooked twice: " .. class .. "." .. name)
        hooks[class][name] = callback
    end
end

-- A fresh copy of the mod, already past onInit.
local function loadMod()
    local game = {
        events = {}, before = {}, after = {}, warnings = {}, messages = {}, printed = {}, around = {}, log = ""
    }

    package.loaded["cet-kit/GameHUD"] = {
        Initialize = function() end,
        ShowWarning = function(text) table.insert(game.warnings, text) end,
        ShowMessage = function(text) table.insert(game.messages, text) end,
    }
    package.loaded["cet-kit/GameUI"] = {
        Observe = function(callback) game.ui = callback end,
        IsScanner = function() return false end,
    }
    for _, name in ipairs({ "quest_tracker", "enemies", "hits", "hit_log" }) do
        package.loaded[name] = nil
    end
    registerForEvent = function(name, callback) game.events[name] = callback end
    Observe, ObserveAfter = hookInto(game.before), hookInto(game.after)
    io.open = function(_, mode)
        if mode == "w" then game.log = "" end
        return { write = function(_, ...) game.log = game.log .. table.concat({ ... }) end, close = function() end }
    end
    GetMod = function(name) error("asked for another mod: " .. name) end
    gamedataAttackType = { Effect = EFFECT, PressureWave = PRESSURE_WAVE }
    hitFlag = setmetatable({}, { __index = function(_, name) return name end })
    entEntity = { GetEntityID = function(entity) return { hash = ffi.new("uint64_t", entity.id) } end }
    ItemID = { GetTDBID = function(itemID) return itemID end }
    gamedataItemType = { Cyb_HealingAbility = "healing cyberware", Cyb_Ability = "cyberware" }
    RPGManager = { GetItemType = function(itemID) return itemID.type end }
    gamedataNPCHighLevelState = { Alerted = "alerted", Combat = "combat", Relaxed = "relaxed" }
    local hero = { kind = HERO, id = HERO_ID, GetNPCsAroundObject = function() return game.around end }
    Game = { GetPlayer = function() return hero end }
    GetDisplayResolution = function() return 3440, 1440 end
    inkWidgetRef = { Get = function(ref) return ref.widget end }
    print = function(text) table.insert(game.printed, text) end
    ImGui, game.drawn = stub.new()
    ImGuiWindowFlags, ImGuiCond = stub.windowFlags, stub.cond

    game.mod = assert(loadfile(root .. "/init.lua"))()
    game.events.onInit()
    return game
end

local function entity(kind, id)
    return {
        kind = kind,
        id = id or (kind == HERO and HERO_ID or 2),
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

-- What GetWeapon gives for { item = n } (an item that can be read) or { id = n } (only an entity).
local function weaponObject(weapon)
    if weapon == nil then return nil end
    return {
        id = weapon.id or 1000 + weapon.item,
        GetItemID = function()
            if weapon.item == nil then error("no item") end
            return { hash = weapon.item, length = 1 }
        end,
    }
end

-- flags: the names of the hitFlag members the game has set on this hit. weapon: see weaponObject.
local function attack(by, attackType, flags, weapon)
    local set = {}
    for _, flag in ipairs(flags or {}) do set[flag] = true end
    return {
        attackData = {
            GetAttackType = function() return attackType end,
            GetInstigator = function() return entity(by) end,
            HasFlag = function(_, flag) return set[flag] == true end,
            WasBlocked = function() return set.WasBlocked == true end,
            WasDeflectedAny = function() return set.WasDeflected == true end,
            GetWeapon = function() return weaponObject(weapon) end,
        },
    }
end

-- The game's function runs between the two hooks, and may change the target.
local function land(game, target, event)
    local name = "DamagePipelineFinalized"
    if game.before.ScriptedPuppet and game.before.ScriptedPuppet[name] then
        game.before.ScriptedPuppet[name](target, event)
    end
    if target.duringHit then target.duringHit() end
    game.after.ScriptedPuppet[name](target, event)
end

local function fight(rank, percentage)
    local game = loadMod()
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    for _ = 1, rank or 0 do game.mod:nextRank() end
    game.mod.styleRankPercentage = percentage or 50
    return game
end

local function near(got, want)
    assert(math.abs(got - want) < 1e-6, ("got %s, wanted %s"):format(tostring(got), want))
end

local function wait(game, seconds)
    for _ = 1, seconds * 60 do game.events.onUpdate(1 / 60) end
end

function tests.works_without_other_mods()
    local game = loadMod()
    game.events.onDraw()
    assert(#game.drawn.shapes == 0, "drew outside combat")
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    game.events.onUpdate(1 / 60)
    game.events.onDraw()
    assert(#game.drawn.shapes >= 20, "nothing was drawn in combat")
end

function tests.dealing_damage_tears()
    local game = fight()
    land(game, entity(GANGER), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 86)
    assert(game.mod.meter.hitFx == 1 and game.mod.meter.slam == 0 and game.mod.meter.shake == 0)
end

function tests.rank_up_slams()
    local game = fight(0, 95)
    land(game, entity(GANGER), attack(HERO, GUN))
    assert(game.mod.styleRank.rank == 1 and game.mod.meter.slam == 1)
    near(game.mod.styleRankPercentage, 31)
    assert(#game.messages == 0, "a rank up also shows a message of the game's own")
end

function tests.no_slam_at_the_top()
    local game = fight(6, 100)
    land(game, entity(GANGER), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 100)
    assert(game.mod.meter.slam == 0 and game.mod.meter.hitFx == 1)
end

function tests.being_hit_shakes()
    local game = fight()
    land(game, entity(HERO), attack(GANGER, GUN))
    near(game.mod.styleRankPercentage, 45)
    assert(game.mod.meter.shake == 1 and game.mod.meter.hitFx == 0)
end

function tests.hits_are_read_once()
    assert(loadMod().before.PlayerPuppet.OnHit == nil, "still scores hits before the game has worked them out")
end

function tests.harmless_attacks_cost_nothing()
    for _, flag in ipairs({ "DealNoDamage", "WasBlocked", "WasDeflected" }) do
        local game = fight()
        land(game, entity(HERO), attack(GANGER, GUN, { flag }))
        near(game.mod.styleRankPercentage, 50)
        assert(game.mod.meter.shake == 0, flag)
    end
end

function tests.harmless_hits_pay_nothing()
    local game = fight()
    land(game, entity(GANGER), attack(HERO, GUN, { "DealNoDamage" }))
    near(game.mod.styleRankPercentage, 50)
end

function tests.friends_fighting_do_not_score()
    local game = fight()
    land(game, entity(GANGER), attack(GANGER, GUN))
    near(game.mod.styleRankPercentage, 50)
end

local function target(method, answer)
    local npc = entity(GANGER)
    npc[method] = function() return answer end
    return npc
end

function tests.surprise_boss_and_downed_pay_extra()
    local cases = {
        { entity(GANGER), 36 },
        { target("IsHostile", false), 39.6 },
        { target("IsBoss", true), 54 },
        { target("IsIncapacitated", true), 43.2 },
    }
    for _, case in ipairs(cases) do
        local game = fight(0, 10)
        land(game, case[1], attack(HERO, GUN))
        near(game.mod.styleRankPercentage, 10 + case[2])
    end
end

-- Being hit makes a neutral enemy hostile, and may down them, before the hit is scored.
function tests.surprise_is_read_before_the_hit_lands()
    local game = fight(0, 10)
    local neutral = target("IsHostile", false)
    neutral.duringHit = function() neutral.IsHostile = function() return true end end
    land(game, neutral, attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 10 + 39.6)

    game = fight(0, 10)
    local falling = entity(GANGER)
    falling.duringHit = function() falling.IsIncapacitated = function() return true end end
    land(game, falling, attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 10 + 36)
end

-- A part of an enemy that the game tracks on its own, as on machines and bosses.
local function weakSpot(owner)
    return {
        id = 99,
        IsPuppet = function() return false end,
        IsPlayer = function() return false end,
        IsDead = function() return false end,
        GetOwner = function() return owner end,
    }
end

-- A fight in which time passes but nothing drains.
local function frozen(rank, percentage)
    local game = fight(rank, percentage)
    game.mod:setPaused(true)
    return game
end

local function crowd()
    return target("IsCrowd", true)
end

function tests.amounts_at_both_ends()
    for _, case in ipairs({ { 0, 36, 5, 0.1 }, { 6, 10, 35, 1.2 } }) do
        local rank, dealt, taken, drained = unpack(case)
        local game = fight(rank)
        land(game, entity(GANGER), attack(HERO, GUN))
        near(game.mod.styleRankPercentage, 50 + dealt)
        game = fight(rank)
        land(game, entity(HERO), attack(GANGER, GUN))
        near(game.mod.styleRankPercentage, 50 - taken)
        game = fight(rank)
        game.events.onUpdate(0.1)
        near(game.mod.styleRankPercentage, 50 - drained)
    end
end

function tests.precise_hits_pay_half_again()
    for _, flags in ipairs({ { "Headshot" }, { "BreachHit" }, { "WeakspotHit" }, { "Headshot", "WeakspotHit" } }) do
        local game = fight(6)
        land(game, entity(GANGER), attack(HERO, GUN, flags))
        near(game.mod.styleRankPercentage, 65)
    end
end

function tests.rapid_hits_pay_by_time()
    local game = frozen(6)
    land(game, entity(GANGER), attack(HERO, GUN))
    game.events.onUpdate(0.25)
    land(game, entity(GANGER), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 62.5)
    game.events.onUpdate(1)
    land(game, entity(GANGER), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 72.5)
end

-- The pellets of a shotgun arrive as separate hits in one frame, in any order.
function tests.one_precise_pellet_makes_the_blast_precise()
    local function blast(isHeadshot)
        local game = frozen(6)
        for pellet = 1, 8 do
            land(game, entity(GANGER), attack(HERO, GUN, isHeadshot(pellet) and { "Headshot" } or {}))
        end
        return game.mod.styleRankPercentage
    end

    near(blast(function(pellet) return pellet == 1 end), 65)
    near(blast(function(pellet) return pellet == 8 end), 65)
    near(blast(function() return true end), 65)
    near(blast(function() return false end), 60)
end

function tests.holding_the_trigger_is_worth_one_hit_a_second()
    local game = frozen(6, 20)
    for _ = 1, 27 do
        land(game, entity(GANGER), attack(HERO, GUN))
        game.events.onUpdate(1 / 9)
    end
    local earned = game.mod.styleRankPercentage - 20
    assert(earned > 36 and earned < 40, earned)
end

function tests.a_burst_costs_one_hit()
    local game = frozen(0)
    for _ = 1, 5 do land(game, entity(HERO), attack(GANGER, GUN)) end
    near(game.mod.styleRankPercentage, 45)
    game.events.onUpdate(1)
    land(game, entity(HERO), attack(GANGER, GUN))
    near(game.mod.styleRankPercentage, 40)
end

local KILL = { "WasKillingBlow" }

local function reward(game, victim, killer)
    game.before.ScriptedPuppet.RewardKiller(victim, killer, 1, true)
end

local function hitWeakSpot(game, part, event)
    game.after.ScriptedWeakspotObject.DamagePipelineFinalized(part, event)
end

function tests.a_kill_pays_a_takedown()
    local game = frozen(0, 10)
    land(game, entity(GANGER), attack(HERO, GUN, KILL))
    near(game.mod.styleRankPercentage, 86)
end

function tests.a_shotgun_kill_pays_once()
    local game = frozen(0, 10)
    for _ = 1, 7 do land(game, entity(GANGER), attack(HERO, GUN)) end
    land(game, entity(GANGER), attack(HERO, GUN, KILL))
    near(game.mod.styleRankPercentage, 86)
end

function tests.bleeding_out_counts()
    local game = frozen(0, 10)
    land(game, entity(GANGER), attack(HERO, EFFECT))
    near(game.mod.styleRankPercentage, 10)
    land(game, entity(GANGER), attack(HERO, EFFECT, KILL))
    near(game.mod.styleRankPercentage, 50)
end

function tests.a_grapple_counts()
    local game = frozen(0, 10)
    reward(game, entity(GANGER), entity(HERO))
    near(game.mod.styleRankPercentage, 50)
end

-- The game starts a finisher with a hit that does no damage. The enemy dies when the animation
-- ends, with no further hit.
local FINISHER = { "DealNoDamage", "FinisherTriggered" }

function tests.a_finisher_pays_like_a_headshot_kill()
    local finished, shot = frozen(6, 20), frozen(6, 20)
    land(finished, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    near(finished.mod.styleRankPercentage, 35)
    assert(finished.mod.meter:tear() > 0, "the blade does not show on the meter")
    finished.events.onUpdate(3)
    reward(finished, entity(GANGER, 7), entity(HERO))
    near(finished.mod.styleRankPercentage, 50)

    land(shot, entity(GANGER, 7), attack(HERO, GUN, { "Headshot", "WasKillingBlow" }))
    near(shot.mod.styleRankPercentage, 50)
end

-- A finisher usually follows a quick combo.
function tests.a_finisher_pays_in_full_right_after_a_hit()
    local game = frozen(6, 20)
    land(game, entity(GANGER, 7), attack(HERO, GUN))
    game.events.onUpdate(0.1)
    land(game, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    near(game.mod.styleRankPercentage, 45)
end

function tests.only_a_finisher_by_V_on_an_enemy_pays()
    local game = frozen(6, 20)
    land(game, entity(HERO), attack(GANGER, GUN, FINISHER))
    land(game, entity(GANGER, 7), attack(GANGER, GUN, FINISHER))
    land(game, crowd(), attack(HERO, GUN, FINISHER))
    near(game.mod.styleRankPercentage, 20)
end

-- A blow can knock the enemy out just before the finisher begins.
function tests.a_finisher_on_a_knocked_out_enemy_pays_once()
    local game = frozen(6, 20)
    reward(game, entity(GANGER, 8), entity(HERO))
    for _ = 1, 2 do land(game, entity(GANGER, 8), attack(HERO, GUN, FINISHER)) end
    near(game.mod.styleRankPercentage, 50)
    reward(game, entity(GANGER, 8), entity(HERO))
    near(game.mod.styleRankPercentage, 50)
end

-- A quick finisher kills in the same frame, and the game may credit nobody.
function tests.a_finisher_credited_to_nobody_pays_the_takedown()
    local game = frozen(6, 20)
    land(game, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    reward(game, entity(GANGER, 7), nil)
    near(game.mod.styleRankPercentage, 50)
end

-- V is locked in the animation: no drain, and no cost for a hit that cannot be dodged.
function tests.nothing_lowers_the_letter_during_a_finisher()
    local game = fight(6, 20)
    land(game, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    wait(game, 1.5)
    reward(game, entity(GANGER, 9), entity(GANGER))
    land(game, entity(HERO), attack(GANGER, GUN))
    wait(game, 1.5)
    near(game.mod.styleRankPercentage, 35)
    assert(game.mod.meter.shake == 0)

    reward(game, entity(GANGER, 7), entity(HERO))
    near(game.mod.styleRankPercentage, 50)
    game.events.onUpdate(0.5)
    near(game.mod.styleRankPercentage, 44)
    land(game, entity(HERO), attack(GANGER, GUN))
    near(game.mod.styleRankPercentage, 9)
end

function tests.an_enemy_going_down_uncredited_ends_the_freeze()
    local game = fight(6, 20)
    land(game, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    game.before.NPCPuppet.OnIncapacitated(entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 50)
    game.events.onUpdate(0.5)
    near(game.mod.styleRankPercentage, 44)
end

-- Sandevistan slows the animation down with everything else; 8.4 seconds were seen.
function tests.the_freeze_has_a_limit()
    local game = fight(6, 60)
    land(game, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    game.events.onUpdate(19.5)
    near(game.mod.styleRankPercentage, 75)
    game.events.onUpdate(1) -- the game never said that the enemy went down
    near(game.mod.styleRankPercentage, 63)
end

function tests.a_new_fight_starts_unfrozen()
    local game = fight(6, 60)
    land(game, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 2)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    game.mod.styleRankPercentage = 50
    game.events.onUpdate(1)
    near(game.mod.styleRankPercentage, 49)
    land(game, entity(GANGER, 7), attack(HERO, GUN, FINISHER))
    near(game.mod.styleRankPercentage, 3)
end

-- The ids are new uint64_t values on every read, which Lua tables tell apart.
function tests.one_takedown_per_enemy()
    local game = frozen(0, 10)
    land(game, entity(GANGER, 7), attack(HERO, GUN, KILL))
    reward(game, entity(GANGER, 7), entity(HERO))
    land(game, entity(GANGER, 7), attack(HERO, EFFECT, KILL))
    near(game.mod.styleRankPercentage, 86)

    game.mod.styleRankPercentage = 10
    reward(game, entity(GANGER, 8), entity(HERO))
    near(game.mod.styleRankPercentage, 50)
end

function tests.a_new_fight_forgets_who_was_down()
    local game = frozen(0, 10)
    reward(game, entity(GANGER, 7), entity(HERO))
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 2)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    reward(game, entity(GANGER, 7), entity(HERO))
    near(game.mod.styleRankPercentage, 40)
end

function tests.nobody_else_is_paid()
    local game = frozen(0, 10)
    reward(game, entity(GANGER), entity(GANGER))
    reward(game, entity(GANGER), nil)
    reward(game, entity(HERO), entity(GANGER))
    reward(game, entity(HERO), entity(HERO))
    reward(game, crowd(), entity(HERO))
    reward(game, target("IsVendor", true), entity(HERO))
    near(game.mod.styleRankPercentage, 10)
end

local function goDown(game, victim)
    game.before.NPCPuppet.OnIncapacitated(victim)
end

-- As in the first logged session: V's last hit, then 9.5 s until something else finished it.
function tests.an_enemy_v_wore_down_pays()
    for _, killer in ipairs({ entity(GANGER, 50), false }) do
        local game = frozen(0, 10)
        land(game, entity(GANGER, 7), attack(HERO, GUN))
        wait(game, 9.5)
        reward(game, entity(GANGER, 7), killer or nil)
        near(game.mod.styleRankPercentage, 86)
        goDown(game, entity(GANGER, 7))
        near(game.mod.styleRankPercentage, 86)
    end
end

function tests.a_worn_down_enemy_without_a_killer_pays()
    local game = frozen(0, 10)
    land(game, entity(GANGER, 7), attack(HERO, GUN))
    wait(game, 9.5)
    goDown(game, entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 86)
end

function tests.wearing_down_is_forgotten_after_ten_seconds()
    local game = frozen(0, 10)
    land(game, entity(GANGER, 7), attack(HERO, GUN))
    wait(game, 10.1)
    reward(game, entity(GANGER, 7), entity(GANGER, 50))
    goDown(game, entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 46)
end

function tests.bleeding_keeps_an_enemy_worn_down()
    local game = frozen(0, 10)
    land(game, entity(GANGER, 7), attack(HERO, GUN))
    wait(game, 8)
    land(game, entity(GANGER, 7), attack(HERO, EFFECT))
    wait(game, 8)
    goDown(game, entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 86)
end

function tests.only_damage_wears_an_enemy_down()
    local game = frozen(0, 10)
    land(game, entity(GANGER, 7), attack(HERO, GUN, { "DealNoDamage" }))
    land(game, entity(GANGER, 7), attack(GANGER, GUN))
    goDown(game, entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 10)
    land(game, entity(GANGER, 8), attack(HERO, GUN))
    goDown(game, entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 46)
end

function tests.a_weak_spot_wears_its_owner_down()
    local game = frozen(6)
    hitWeakSpot(game, weakSpot(entity(GANGER, 7)), attack(HERO, GUN))
    goDown(game, entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 80)
end

function tests.a_worn_down_civilian_pays_nothing()
    local game = frozen(0)
    land(game, crowd(), attack(HERO, GUN))
    reward(game, crowd(), entity(GANGER, 50))
    goDown(game, crowd())
    near(game.mod.styleRankPercentage, 35)
end

function tests.a_new_fight_forgets_who_was_worn_down()
    local game = frozen(0, 10)
    land(game, entity(GANGER, 7), attack(HERO, GUN))
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 2)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    goDown(game, entity(GANGER, 7))
    near(game.mod.styleRankPercentage, 0)
end

function tests.a_weak_spot_object_is_precise()
    for _, flags in ipairs({ {}, KILL }) do -- the killing blow is to the part, not the enemy
        local game = frozen(6)
        hitWeakSpot(game, weakSpot(entity(GANGER)), attack(HERO, GUN, flags))
        near(game.mod.styleRankPercentage, 65)
    end
end

function tests.an_ordinary_hit_is_not_a_weak_spot()
    local game = frozen(6)
    hitWeakSpot(game, entity(GANGER), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 50)
end

function tests.a_weak_spot_without_a_living_owner()
    local game = frozen(6)
    hitWeakSpot(game, weakSpot(nil), attack(HERO, GUN))
    hitWeakSpot(game, weakSpot(target("IsDead", true)), attack(HERO, GUN))
    hitWeakSpot(game, weakSpot(weakSpot(nil)), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 50)
end

function tests.civilians_still_cost_the_same()
    local game = frozen(0)
    land(game, crowd(), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 35)
    land(game, entity(GANGER), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 71)

    game = frozen(6)
    land(game, crowd(), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 27.5)
end

function tests.a_shotgun_blast_on_a_civilian_costs_once()
    local game = frozen(0)
    for _ = 1, 8 do land(game, crowd(), attack(HERO, GUN)) end
    near(game.mod.styleRankPercentage, 35)
    game.events.onUpdate(0.5)
    land(game, crowd(), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 27.5)
end

function tests.civilian_and_enemy_in_one_blast()
    local game = frozen(0)
    land(game, crowd(), attack(HERO, GUN))
    land(game, entity(GANGER), attack(HERO, GUN))
    near(game.mod.styleRankPercentage, 71)
end

function tests.pellets_split_between_civilians_and_enemies()
    local game = frozen(0)
    for _ = 1, 4 do
        land(game, crowd(), attack(HERO, GUN))
        land(game, entity(GANGER), attack(HERO, GUN))
    end
    near(game.mod.styleRankPercentage, 71)
end

-- What one hit pays at D, measured from an empty meter a full second after the last hit.
local function pay(game, event)
    wait(game, 1)
    game.mod:resetRank()
    game.mod.styleRankPercentage = 0
    land(game, entity(GANGER), event)
    return game.mod.styleRankPercentage
end

local GUN_A, GUN_B = { item = 1 }, { item = 2 }

function tests.repeating_a_weapon_pays_less()
    local game = frozen(0)
    local want = { 36, 36, 36, 36, 36, 36, 36, 36, 34.2, 32.4, 30.6, 28.8, 27, 25.2, 25.2 }
    for _, amount in ipairs(want) do near(pay(game, attack(HERO, GUN, {}, GUN_A)), amount) end
end

function tests.another_weapon_starts_again()
    local game = frozen(0)
    for _ = 1, 8 do pay(game, attack(HERO, GUN, {}, GUN_A)) end
    near(pay(game, attack(HERO, GUN, {}, GUN_A)), 34.2)
    near(pay(game, attack(HERO, GUN, {}, GUN_B)), 36)
    near(pay(game, attack(HERO, GUN, {}, GUN_A)), 36)
end

function tests.rapid_hits_count_by_time()
    local game = frozen(0)
    land(game, entity(GANGER), attack(HERO, GUN, {}, GUN_A))
    for _ = 1, 28 do
        game.events.onUpdate(0.25)
        land(game, entity(GANGER), attack(HERO, GUN, {}, GUN_A))
    end
    near(pay(game, attack(HERO, GUN, {}, GUN_A)), 34.2)
end

function tests.a_shotgun_blast_counts_once()
    local game = frozen(0)
    for _ = 1, 8 do
        wait(game, 1)
        for _ = 1, 8 do land(game, entity(GANGER), attack(HERO, GUN, {}, GUN_A)) end
    end
    near(pay(game, attack(HERO, GUN, {}, GUN_A)), 34.2)
end

function tests.an_unreadable_weapon_pays_in_full()
    local game = frozen(0)
    for _ = 1, 8 do pay(game, attack(HERO, GUN, {}, GUN_A)) end
    local broken = attack(HERO, GUN)
    broken.attackData.GetWeapon = function() error("no such method") end
    near(pay(game, broken), 36)
    near(pay(game, attack(HERO, GUN)), 36)
    near(pay(game, attack(HERO, GUN, {}, GUN_A)), 34.2)
end

function tests.the_entity_keys_a_weapon_without_an_item()
    local game = frozen(0)
    for _ = 1, 8 do pay(game, attack(HERO, GUN, {}, { id = 9 })) end
    near(pay(game, attack(HERO, GUN, {}, { id = 9 })), 34.2)
end

function tests.a_headshot_multiplies_the_reduced_pay()
    local game = frozen(0)
    for _ = 1, 8 do pay(game, attack(HERO, GUN, {}, GUN_A)) end
    near(pay(game, attack(HERO, GUN, { "Headshot" }, GUN_A)), 51.3)
end

function tests.weak_spots_count_towards_the_weapon()
    local game = frozen(0)
    for _ = 1, 8 do
        wait(game, 1)
        hitWeakSpot(game, weakSpot(entity(GANGER)), attack(HERO, GUN, {}, GUN_A))
    end
    near(pay(game, attack(HERO, GUN, {}, GUN_A)), 34.2)
end

function tests.takedowns_are_not_reduced()
    local game = frozen(0)
    for _ = 1, 14 do pay(game, attack(HERO, GUN, {}, GUN_A)) end
    near(pay(game, attack(HERO, GUN, { "Headshot", "WasKillingBlow" }, GUN_A)), 25.2 * 1.5 + 40)
end

function tests.a_new_fight_starts_the_count_again()
    local game = frozen(0)
    for _ = 1, 9 do pay(game, attack(HERO, GUN, {}, GUN_A)) end
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 2)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    game.mod:setPaused(true)
    near(pay(game, attack(HERO, GUN, {}, GUN_A)), 36)
end

function tests.fall_damage_shakes()
    local game = fight()
    land(game, entity(HERO), attack(HERO, PRESSURE_WAVE))
    near(game.mod.styleRankPercentage, 46.25)
    assert(game.mod.meter.shake == 1)
end

function tests.harmless_landing_does_nothing()
    local game = fight()
    land(game, entity(HERO), attack(HERO, PRESSURE_WAVE, { "DealNoDamage" }))
    near(game.mod.styleRankPercentage, 50)
    assert(game.mod.meter.shake == 0)
end

function tests.drain_and_heals_do_not_shake()
    local game = fight()
    game.events.onUpdate(0.1)
    near(game.mod.styleRankPercentage, 49.9)
    game.before.ItemActionsHelper[HEAL_ITEM](entity(HERO), {})
    near(game.mod.styleRankPercentage, 46.15)
    assert(game.mod.meter.shake == 0 and game.mod.meter:tear() == 0)
end

function tests.a_healing_item_costs()
    local game = frozen(0)
    game.before.ItemActionsHelper[HEAL_ITEM](entity(HERO), {})
    near(game.mod.styleRankPercentage, 46.25)
    assert(game.mod.meter.shake == 0)
end

-- Blood Pump takes over the heal button and skips the healing item's functions.
function tests.healing_cyberware_costs_like_a_healing_item()
    local game = frozen(0, 50)
    game.before.ItemActionsHelper[USE_ITEM](entity(HERO), { type = gamedataItemType.Cyb_HealingAbility })
    near(game.mod.styleRankPercentage, 46.25)
    assert(game.mod.meter.shake == 0)
end

-- Sandevistan, Berserk and optical camo are used through the same function.
function tests.other_cyberware_costs_nothing()
    local game = frozen(0, 50)
    game.before.ItemActionsHelper[USE_ITEM](entity(HERO), { type = gamedataItemType.Cyb_Ability })
    near(game.mod.styleRankPercentage, 50)
end

-- Biomonitor, Second Heart and perks. The effector fires a healing item without the player.
function tests.other_heals_cost_nothing()
    local game = frozen(0)
    game.before.PlayerPuppet.OnHealthUpdateEvent(entity(HERO), { healthDifference = 30 })
    game.before.UseConsumableEffector.ActionOn({}, entity(HERO))
    game.before.UseConsumableEffector.RepeatedAction({}, entity(HERO))
    near(game.mod.styleRankPercentage, 50)
end

function tests.an_automatic_heal_alongside_an_item_adds_nothing()
    local game = frozen(0)
    game.before.ItemActionsHelper[HEAL_ITEM](entity(HERO), {})
    game.before.UseConsumableEffector.ActionOn({}, entity(HERO))
    near(game.mod.styleRankPercentage, 46.25)
end

function tests.drain_rank_down_has_no_slam()
    local game = fight(2, 0.01)
    game.events.onUpdate(1 / 60)
    assert(game.mod.styleRank.rank == 1 and game.mod.meter.slam == 0)
    assert(game.mod.meter.level > 90, "the new letter starts full")
end

function tests.level_follows_the_score()
    local game = fight(0, 80)
    for _ = 1, 30 do game.events.onUpdate(1 / 60) end
    assert(math.abs(game.mod.meter.level - game.mod.styleRankPercentage) < 2)
end

function tests.hiding_mid_slam_comes_back_calm()
    local game = fight(0, 95)
    land(game, entity(GANGER), attack(HERO, GUN))
    game.ui({ isScanner = true })
    game.events.onUpdate(1 / 60)
    game.events.onDraw()
    assert(#game.drawn.shapes == 0, "drew in the scanner")
    game.ui({ isDefault = true })
    assert(game.mod.meter:tear() == 0)
    near(game.mod.meter.level, game.mod.styleRankPercentage)
end

-- The game reports the shot that starts a fight just before the fight itself.
function tests.opening_shot_counts()
    local game = loadMod()
    land(game, entity(GANGER), attack(HERO, GUN))
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    game.events.onUpdate(1 / 60)
    assert(game.mod:isDisplaying() and game.mod.styleRankPercentage > 20)
end

function tests.style_from_before_the_fight_fades()
    local game = loadMod()
    land(game, entity(GANGER), attack(HERO, GUN))
    wait(game, 4)
    near(game.mod.styleRankPercentage, 36)
    wait(game, 2)
    assert(game.mod.styleRankPercentage == 0, "a hit from 6 seconds ago still counts")
end

function tests.a_rank_from_before_the_fight_fades()
    local game = loadMod()
    for _ = 1, 3 do
        land(game, entity(GANGER), attack(HERO, GUN))
        wait(game, 1)
    end
    assert(game.mod.styleRank.rank == 1)
    wait(game, 6)
    assert(game.mod.styleRank.rank == 0 and game.mod.styleRank.title == "Dull")
end

function tests.each_opening_hit_restarts_the_wait()
    local game = loadMod()
    land(game, entity(GANGER), attack(HERO, GUN))
    wait(game, 4)
    land(game, entity(GANGER), attack(HERO, GUN))
    wait(game, 4)
    near(game.mod.styleRankPercentage, 72)
end

function tests.a_fight_without_hits_does_not_fade()
    local game = fight(3, 60)
    wait(game, 6)
    assert(game.mod:isActive() and game.mod.styleRank.rank == 3)
    assert(game.mod.styleRankPercentage > 0)
end

-- The game says stealth (3) when V is crouched and no enemy is tracking them any more.
function tests.stealth_leaves_the_meter_alone()
    local game = fight(3, 60)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 3)
    assert(game.mod:isDisplaying() and game.mod.styleRank.rank == 3)
    near(game.mod.styleRankPercentage, 60)
    game.events.onUpdate(0.1)
    near(game.mod.styleRankPercentage, 59.35)
end

function tests.being_found_again_continues_the_fight()
    local game = fight(3, 60)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 3)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    assert(game.mod.styleRank.rank == 3 and game.mod:isDisplaying())
    assert(#game.warnings == 1, "the opening message was shown again")
end

local function someone(state, friendly)
    return {
        IsActive = function() return true end,
        IsHostile = function() return not friendly end,
        GetHighLevelStateFromBlackboard = function() return state end,
    }
end

-- A fight V has just slipped out of, or won, while crouched.
local function hidden(around)
    local game = fight(3, 90)
    game.around = around
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 3)
    return game
end

function tests.a_fight_won_while_crouched_ends()
    local game = hidden({})
    wait(game, 1.5)
    assert(not game.mod:isDisplaying() and not game.mod:isActive(), "the letter stayed")
    assert(game.mod.styleRank.rank == 0)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 2) -- V stands up
    assert(#game.warnings == 2 and game.warnings[2] == "You've done great", "one closing message")
end

function tests.the_letter_stays_while_enemies_search()
    for _, state in ipairs({ "alerted", "combat" }) do
        local game = hidden({ someone("relaxed"), someone(state) })
        wait(game, 3)
        assert(game.mod:isDisplaying() and game.mod.styleRank.rank == 3, state)
    end
end

function tests.the_fight_ends_when_they_give_up()
    local game = hidden({ someone("alerted") })
    wait(game, 2)
    game.around = { someone("relaxed") }
    wait(game, 1.5)
    assert(not game.mod:isDisplaying())
end

function tests.only_living_enemies_keep_a_fight_going()
    local down = someone("alerted")
    down.IsActive = function() return false end
    local game = hidden({ down, someone("alerted", true) })
    wait(game, 1.5)
    assert(not game.mod:isDisplaying())
end

function tests.found_again_stops_the_search_check()
    local game = hidden({ someone("alerted") })
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    game.around = {}
    wait(game, 3)
    assert(game.mod:isDisplaying(), "ended a running fight")
end

function tests.unreadable_enemies_end_the_fight_and_say_so()
    local game = hidden({ {} })
    wait(game, 1.5)
    assert(not game.mod:isDisplaying() and #game.printed == 1)
end

function tests.leaving_stealth_ends_the_fight()
    local game = fight(3, 60)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 3)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 2)
    assert(not game.mod:isActive() and game.mod.styleRank.rank == 0)
    assert(game.warnings[#game.warnings] == "You've done great")
end

function tests.sneaking_does_not_start_the_meter()
    local game = loadMod()
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 3)
    assert(not game.mod:isActive() and not game.mod:isDisplaying())
    assert(#game.warnings == 0)
end

function tests.opening_on_a_civilian_earns_nothing()
    local game = loadMod()
    local civilian = entity("civilian")
    civilian.IsCrowd = function() return true end
    land(game, civilian, attack(HERO, GUN))
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 1)
    assert(game.mod:isDisplaying() and game.mod.styleRankPercentage == 0)
end

-- The game's quest tracker, whose panel is this high in the game's own units.
local function tracker(height)
    local panel = { GetDesiredSize = function() return { X = 650, Y = height } end }
    return { questTrackerContainer = { widget = { parentWidget = panel } } }
end

local function titleAt(game)
    game.events.onDraw()
    local shapes = game.drawn.shapes
    return shapes[#shapes].points[1][2]
end

function tests.meter_follows_the_quest_text()
    local game = fight()
    local usual = titleAt(game)
    game.before.QuestTrackerGameController.OnInitialize(tracker(274)) -- two lines, as measured in game
    near(titleAt(game), usual)
    game.before.QuestTrackerGameController.OnInitialize(tracker(480))
    assert(titleAt(game) > usual + 20, "stayed put under a long quest text")
    game.before.QuestTrackerGameController.OnUninitialize()
    near(titleAt(game), usual)
end

-- After reloading the mods the tracker exists already and is not set up again.
function tests.finds_the_quest_text_after_a_reload()
    local game = fight()
    local usual = titleAt(game)
    game.before.QuestTrackerGameController.OnMenuUpdate(tracker(480))
    assert(titleAt(game) > usual + 20)
end

function tests.unreadable_quest_text_is_reported_once()
    local game = fight()
    local usual = titleAt(game)
    game.before.QuestTrackerGameController.OnInitialize({})
    near(titleAt(game), usual)
    near(titleAt(game), usual)
    assert(#game.printed == 1, #game.printed .. " messages in the console")
end

local function logged(game, source)
    local found = {}
    for line in game.log:gmatch("[^\n]+") do
        if line:match("^[%d.]+ (%S+)") == source then table.insert(found, line) end
    end
    return found
end

local function has(line, ...)
    for _, part in ipairs({ ... }) do
        assert((" " .. line .. " "):find(" " .. part .. " ", 1, true), part .. " is not in: " .. tostring(line))
    end
end

function tests.hits_are_logged()
    local game = frozen(0, 10)
    land(game, entity(GANGER), attack(HERO, GUN, { "Headshot" }))
    wait(game, 1.1)
    local lines = logged(game, "hit")
    assert(#lines == 1, #lines .. " lines")
    has(lines[1], "headshot=true", "killingBlow=false", "before=0:10.0", "after=0:64.0", "id=2ULL", "IsHostile=true")
end

function tests.weapons_are_logged()
    local game = frozen(0, 10)
    land(game, entity(GANGER), attack(HERO, GUN, {}, GUN_A))
    land(game, entity(GANGER), attack(HERO, GUN, {}, { id = 9 }))
    wait(game, 1.1)
    local lines = logged(game, "hit")
    has(lines[1], "weapon=item:1:1")
    has(lines[2], "weapon=entity:9ULL")
end

-- A grenade has no weapon; a weapon that cannot be read is not the same thing.
function tests.an_unreadable_weapon_is_logged_as_unknown()
    local game = frozen(0, 10)
    local broken = attack(HERO, GUN)
    broken.attackData.GetWeapon = function() error("no such method") end
    land(game, entity(GANGER), broken)
    land(game, entity(GANGER), attack(HERO, GUN))
    wait(game, 1.1)
    local lines = logged(game, "hit")
    has(lines[1], "weapon=?")
    assert(not lines[2]:find("weapon=", 1, true), lines[2])
end

function tests.dropped_hits_are_logged_too()
    local game = frozen(0, 10)
    land(game, entity(GANGER), attack(HERO, GUN, { "DealNoDamage" }))
    hitWeakSpot(game, weakSpot(nil), attack(HERO, GUN))
    wait(game, 1.1)
    has(logged(game, "hit")[1], "noDamage=true", "after=0:10.0")
    has(logged(game, "weakspot")[1], "IsHostile=?")
end

function tests.heals_are_logged()
    local game = frozen(0, 10)
    game.before.ItemActionsHelper[HEAL_ITEM](entity(HERO), {})
    game.before.UseConsumableEffector.ActionOn({}, entity(HERO))
    game.before.PlayerPuppet.OnHealthUpdateEvent(entity(HERO), { healthDifference = 30 })
    game.before.PlayerPuppet.OnHealthUpdateEvent(entity(HERO), { healthDifference = 0.05 })
    wait(game, 1.1)
    assert(#logged(game, "heal") == 1 and #logged(game, "autoheal") == 1)
    local health = logged(game, "health")
    assert(#health == 1, #health .. " health lines")
    has(health[1], "healthDifference=30")
end

function tests.a_finisher_is_logged()
    local game = frozen(0, 10)
    land(game, entity(GANGER), attack(HERO, GUN, FINISHER))
    wait(game, 1.1)
    has(logged(game, "hit")[1], "finisher=true", "after=0:64.0")
end

function tests.cyberware_use_is_logged()
    local game = frozen(0, 50)
    game.before.ItemActionsHelper[USE_ITEM](entity(HERO), { type = gamedataItemType.Cyb_HealingAbility })
    game.before.ItemActionsHelper[USE_ITEM](entity(HERO), { type = gamedataItemType.Cyb_Ability })
    wait(game, 1.1)
    assert(#logged(game, "heal") == 1 and #logged(game, "useitem") == 1)
    has(logged(game, "heal")[1], "before=0:50.0", "after=0:46.2", "type=healing cyberware")
    has(logged(game, "useitem")[1], "type=cyberware")
end

function tests.an_unpaid_knock_out_is_visible()
    local game = frozen(0, 10)
    game.before.NPCPuppet.OnIncapacitated(entity(GANGER, 7))
    land(game, entity(GANGER, 8), attack(HERO, GUN, KILL))
    game.before.NPCPuppet.OnIncapacitated(entity(GANGER, 8))
    wait(game, 1.1)
    local lines = logged(game, "down")
    has(lines[1], "id=7ULL", "paid=false")
    has(lines[2], "id=8ULL", "paid=true")
end

function tests.credit_for_a_takedown_is_logged()
    local game = frozen(0, 10)
    reward(game, entity(GANGER), entity(HERO))
    reward(game, entity(GANGER), entity(GANGER))
    wait(game, 1.1)
    has(logged(game, "reward")[1], "byV=true", "killType=1", "before=0:10.0", "after=0:50.0")
    has(logged(game, "reward")[2], "byV=false")
end

-- Some of what the scoring reads is only known from the game's scripts, not from CET.
function tests.an_unknown_game_call_does_not_stop_scoring()
    local game = frozen(0, 10)
    local event = attack(HERO, GUN)
    event.attackData.WasBlocked = function() error("no such method") end
    local hasFlag = event.attackData.HasFlag
    event.attackData.HasFlag = function(self, flag)
        if flag == "BreachHit" then error("no such member") end
        return hasFlag(self, flag)
    end
    land(game, entity(GANGER), event)
    near(game.mod.styleRankPercentage, 46)
    wait(game, 1.1)
    has(logged(game, "hit")[1], "breach=?", "stopped=?", "headshot=false")
end

function tests.an_unknown_block_still_costs()
    local game = frozen(0)
    local event = attack(GANGER, GUN)
    event.attackData.WasBlocked = function() error("no such method") end
    land(game, entity(HERO), event)
    near(game.mod.styleRankPercentage, 45)
end

function tests.a_broken_log_does_not_stop_scoring()
    local game = frozen(0, 10)
    io.open = function() return nil, "no access" end
    for _ = 1, 3 do
        land(game, entity(GANGER), attack(HERO, GUN))
        wait(game, 1)
    end
    assert(game.mod.styleRank.rank == 1, "stopped scoring")
    assert(#game.printed == 1, #game.printed .. " messages in the console")
end

function tests.combat_end_resets()
    local game = fight(3, 60)
    game.events.onUpdate(1 / 60)
    game.before.PlayerPuppet.OnCombatStateChanged(nil, 2)
    assert(game.mod.meter.level == 0 and game.mod.styleRank.rank == 0)
    assert(game.warnings[#game.warnings] == "You've done great")
    game.events.onUpdate(1 / 60)
    game.events.onDraw()
    assert(#game.drawn.shapes == 0)
end

return tests
