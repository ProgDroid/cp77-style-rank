local Enemies = require("enemies")
local GameHUD = require("cet-kit/GameHUD")
local GameUI = require("cet-kit/GameUI")
local Hits = require("hits")
local HitLog = require("hit_log") -- temporary, see hit_log.lua
local Meter = require("meter")
local QuestTracker = require("quest_tracker")

local styleRankMax = 6

-- The balance. Style points at the lowest and the highest rank, in a straight line between:
-- forgiving at D, strict at SSS. Where the numbers come from:
-- docs/superpowers/specs/2026-12-20-headshots-and-balance-design.md
local hitPay = { 36, 10 }
local takedownPay = { 40, 15 }
local hurtCost = { 5, 35 }
local civilianCost = { 15, 22.5 }
local drainPerSecond = { 1, 12 }

-- A headshot, or another spot that takes aiming.
local preciseFactor = 1.5

-- Repeating one weapon: its first hits pay in full, then each pays a step less, down to the
-- floor. A hit with another weapon starts the count again.
local fullPayHits = 8
local repetitionStep = 0.05
local repetitionFloor = 0.7

-- Seconds. A hit sooner than this after the last one pays in proportion, so that holding
-- the trigger is worth about one hit a second; hits on civilians cost the same way, so that
-- a shotgun blast costs once. Being hit costs once in this time.
local fullHitInterval = 1
local hurtInterval = 1

-- Seconds. An enemy that goes down this soon after V last damaged it is V's takedown,
-- whoever or whatever finished it.
local wornDownDuration = 10

-- Seconds. Nothing lowers the letter while V is locked in a finisher, which takes 3, or much
-- longer in slow motion. The enemy going down ends it; this is the limit if the game never
-- says so.
local finisherLimit = 20

local function atRank(range, rank)
    return range[1] + (range[2] - range[1]) * rank / styleRankMax
end

-- The shot that opens a fight lands just before the fight starts, so style earned
-- outside one is kept for this many seconds after the last hit, then forgotten.
local openingStyleDuration = 5

-- The values of the game's PlayerCombatState that matter here. Stealth means crouched
-- with no enemy tracking V; crouching in the middle of a fight is still combat.
local combatState = { inCombat = 1, outOfCombat = 2, stealth = 3 }

-- Seconds between checks for enemies still searching for V in stealth. The first check
-- waits too, so that the enemies have settled into searching.
local searchCheckInterval = 1

local styleHealFactor = 0.75
local styleSelfDamageFactor = 1.5
local styleFallDamageFactor = 0.75
local styleExecutionFactor = 1.2
local styleSurpriseFactor = 1.1
local styleBossFactor = 1.5

-- Per-event multipliers applied to the base style change. Pure functions of the
-- running factor, so they are plain locals rather than methods.
local function factorSelfDamage(factor)
    return factor * styleSelfDamageFactor
end

local function factorExecution(factor)
    return factor * styleExecutionFactor
end

local function factorSurprise(factor)
    return factor * styleSurpriseFactor
end

local function factorBoss(factor)
    return factor * styleBossFactor
end

-- What hitting this target is worth, going by the state it is in.
local function factorTarget(target)
    local factor = 1

    if not target:IsHostile() then
        factor = factorSurprise(factor)
    end

    if target:IsBoss() then
        factor = factorBoss(factor)
    end

    if target:IsIncapacitated() then
        factor = factorExecution(factor)
    end

    return factor
end

local styleInitMessage = "Time to prove your worth"
local styleInitMessageDuration = 3
local styleDissDuration = 2
local styleEndMessageDuration = 5

local styleTitles = {
    "Dull",
    "Competent",
    "Badass",
    "Amazing",
    "Super",
    "Shmoovin'",
    "SMOKIN' SEXY STYLE"
}

local styleMessages = {
    "You've done poorly",           -- Dull
    "You've done OK",               -- Competent
    "You've done well",             -- Badass
    "You've done great",            -- Amazing
    "You've done incredible",       -- Super
    "You've done absolutely grand", -- Shmoovin'
    "You're a beast"                -- SMOKIN' SEXY STYLE
}

local styleDisses = {
    "You suck",
    "Damn, you're bad",
    "Welp...",
    "Yawn",
    "Yikes..."
}

local StyleRank = {
    rank = 0,
    title = styleTitles[1],
    message = styleMessages[1]
}

local StylishCombat = {
    description = "Stylish combat meter",
    active = false,
    displayStyleMeter = false,
    styleRankPercentage = 0,
    lastWeapon = nil,
    sameWeaponHits = 0,
    sinceEarned = math.huge,
    sinceHit = math.huge,
    sinceHurt = math.huge,
    sinceCivilianHit = math.huge,
    lastHitPay = 0,
    lastHitPrecise = false,
    downed = {},
    clock = 0,
    damagedAt = {},
    finished = {},
    finishing = nil,
    finishingSince = 0,
    hidden = false,
    sinceSearchCheck = 0,
    styleRank = StyleRank,
    meter = Meter.new(),
    paused = false
}

function StylishCombat.new()
    registerForEvent("onInit", function ()
        GameHUD.Initialize()
        QuestTracker.observe()

        GameUI.Observe(function(state)
            local inPlay = StylishCombat:isActive() and
                (state.isDefault or state.isScanner) and
                not state.isMenu and
                not state.isPopup and
                not state.isLoading

            -- The scanner hides the meter but does not stop the drain, since the
            -- fight carries on behind it.
            StylishCombat:setDisplay(inPlay and not state.isScanner)
            StylishCombat:setPaused(not inPlay)
        end)

        Observe('PlayerPuppet', 'OnCombatStateChanged', function(_, newState)
            -- Stealth neither starts a fight nor ends one that enemies have not given up on.
            if newState == combatState.stealth then
                StylishCombat:hide()
                return
            end

            if newState == combatState.inCombat then
                -- Already active when V slipped into stealth and was found again.
                if not StylishCombat:isActive() then
                    GameHUD.ShowWarning(styleInitMessage, styleInitMessageDuration)
                end

                StylishCombat:start()
                return
            end

            if newState == combatState.outOfCombat then
                StylishCombat:finish()
            else
                StylishCombat:reset()
            end
        end)

        Observe('PlayerPuppet', 'OnDeath', function()
            if StylishCombat:isActive() then
                GameHUD.ShowWarning(styleDisses[math.random(1, #styleDisses)], styleDissDuration)
            end

            StylishCombat:resetStyleMeter()
            StylishCombat:resetRank()
        end)

        -- The game reacts to the hit inside this function, which turns a neutral target
        -- hostile and may down it. The bonuses go by what the target was before that.
        local targetFactor = 1

        Observe('ScriptedPuppet', 'DamagePipelineFinalized', function(self)
            targetFactor = self ~= nil and not self:IsPlayer() and factorTarget(self) or 1
        end)

        ObserveAfter('ScriptedPuppet', 'DamagePipelineFinalized', function(self, event)
            local hit, before = Hits.read(self, event), StylishCombat:standing()
            StylishCombat:scoreHit(self, hit, targetFactor)

            if hit ~= nil then
                hit.factor, hit.before, hit.after = targetFactor, before, StylishCombat:standing()
                HitLog.add("hit", self, hit)
            end
        end)

        -- Some machines and bosses have weak spots that are objects of their own. Name this
        -- class, not its parent: that one inherits the function, so CET would catch every hit.
        ObserveAfter('ScriptedWeakspotObject', 'DamagePipelineFinalized', function(self, event)
            local hit, before = Hits.read(self, event), StylishCombat:standing()
            StylishCombat:scoreWeakSpot(self, hit)

            local fields = hit or { unreadable = true }
            fields.before, fields.after = before, StylishCombat:standing()
            HitLog.add("weakspot", self, fields)
        end)

        -- Covers takedowns without a damaging hit, such as grapples. The game may call it
        -- twice for one enemy, knocked out and then finished.
        Observe('ScriptedPuppet', 'RewardKiller', function(self, killer, killType, nonlethal)
            local byV, before = killer ~= nil and killer:IsPlayer(), StylishCombat:standing()

            if self ~= nil then
                if byV then StylishCombat:tookDown(self) else StylishCombat:wentDown(self) end
                StylishCombat:endedFinisher(self)
            end

            HitLog.add("reward", self, {
                byV = byV, killType = killType, nonlethal = nonlethal,
                before = before, after = StylishCombat:standing()
            })
        end)

        -- Covers knock-outs the game credits to nobody. The log shows any still unpaid.
        Observe('NPCPuppet', 'OnIncapacitated', function(self)
            StylishCombat:wentDown(self)
            StylishCombat:endedFinisher(self)
            HitLog.add("down", self, { paid = StylishCombat:wasDowned(self) })
        end)

        -- Only a heal the player triggers costs style, and the heal button has two routes. Both are
        -- static functions, so there is no self, and CET needs a scripted static's full name: the
        -- name, then its parameters' types. UseConsumableEffector heals without the player and
        -- calls neither. See
        -- docs/superpowers/specs/2026-12-20-civilians-heals-repetition-design.md.
        local function playerHeals(fields)
            fields.before = StylishCombat:standing()
            StylishCombat:healed()
            fields.after = StylishCombat:standing()
            HitLog.add("heal", Game.GetPlayer(), fields)
        end

        -- A healing item, once its use animation gets there.
        Observe('ItemActionsHelper', 'UseHealCharge;GameObjectItemID', function()
            playerHeals({})
        end)

        -- Healing cyberware (Blood Pump) replaces the item and has no animation. All other
        -- cyberware V activates comes through here too.
        Observe('ItemActionsHelper', 'UseItem;GameObjectItemID', function(_, itemID)
            local itemType = RPGManager.GetItemType(itemID)
            if itemType == gamedataItemType.Cyb_HealingAbility then
                playerHeals({ type = itemType })
            else
                HitLog.add("useitem", Game.GetPlayer(), { type = itemType })
            end
        end)

        -- Logged only, to show which automatic heals reach CET.
        local function automaticHeal(_, owner)
            HitLog.add("autoheal", owner or Game.GetPlayer(), {})
        end
        Observe('UseConsumableEffector', 'ActionOn', automaticHeal)
        Observe('UseConsumableEffector', 'RepeatedAction', automaticHeal)

        -- A rise in health costs nothing by itself: it cannot tell who healed. Logged only.
        Observe('PlayerPuppet', 'OnHealthUpdateEvent', function(self, event)
            if self == nil or
                event == nil or
                event.healthDifference == nil or
                event.healthDifference <= 1 then -- passive regeneration
                    return
            end

            if entEntity.GetEntityID(self).hash == entEntity.GetEntityID(Game.GetPlayer()).hash then
                HitLog.add("health", self, { healthDifference = event.healthDifference })
            end
        end)

        -- TODO Add modifier logic
    end)

    registerForEvent("onDraw", function()
        if StylishCombat:isDisplaying() then
            StylishCombat.meter:draw(
                StylishCombat.styleRank.rank, StylishCombat.styleRank.title, QuestTracker.bottom())
        end
    end)

    registerForEvent('onUpdate', function(delta)
        StylishCombat:passTime(delta)
        HitLog.update(delta)

        if not StylishCombat:isActive() then
            StylishCombat:forgetOldStyle()
        elseif not StylishCombat:isPaused() then
            StylishCombat:tick(delta)
        end

        StylishCombat.meter:update(delta, StylishCombat.styleRankPercentage, StylishCombat:isDisplaying())
    end)

    return StylishCombat
end

function StylishCombat:setRankValues()
    self.styleRank.title = styleTitles[self.styleRank.rank + 1]
    self.styleRank.message = styleMessages[self.styleRank.rank + 1]
end

function StylishCombat:nextRank()
    local oldRank = self.styleRank.rank
    self.styleRank.rank = math.min(self.styleRank.rank + 1, styleRankMax)
    self:setRankValues()

    return self.styleRank.rank ~= oldRank
end

function StylishCombat:previousRank()
    local oldRank = self.styleRank.rank
    self.styleRank.rank = math.max(self.styleRank.rank - 1, 0)
    self:setRankValues()

    return self.styleRank.rank ~= oldRank
end

function StylishCombat:resetRank()
    self.styleRank.rank = 0
    self:setRankValues()
end

function StylishCombat:resetStyleMeter()
    self.styleRankPercentage = 0
    self.meter:reset()
    self:setDisplay(false)
end

function StylishCombat:reduceStyle(amount)
    self.styleRankPercentage = self.styleRankPercentage - amount

    if self.styleRankPercentage < 0 then
        if self:previousRank() then
            self.styleRankPercentage = self.styleRankPercentage + 100
            self.meter:rankDown()
        else
            self.styleRankPercentage = 0
        end
    end
end

function StylishCombat:increaseStyle(amount)
    self.styleRankPercentage = self.styleRankPercentage + amount

    if self.styleRankPercentage > 100 then
        if self:nextRank() then
            self.styleRankPercentage = self.styleRankPercentage - 100
            self.meter:rankUp()
        else
            self.styleRankPercentage = 100
        end
    end
end

local function isCivilian(target)
    -- The crowd includes cops on patrol. The owner wants shooting them to cost
    -- style too (2026-12-20); cops who come after V are not crowd, and pay.
    return target:IsVendor() or target:IsCrowd()
end

-- The hash is a 64-bit number, which as a table key only ever equals itself.
local function idOf(target)
    return tostring(entEntity.GetEntityID(target).hash)
end

-- hit comes from Hits.read.
function StylishCombat:scoreHit(target, hit, targetFactor)
    if hit == nil then
        return
    end

    -- Hits on the dead carry noDamage, as do normal landings.
    if not hit.noDamage and hit.byV then
        self.damagedAt[idOf(target)] = self.clock
    end

    if not hit.noDamage and not hit.effect then
        if hit.onV then
            self:scoreHitOnV(hit)
        elseif isCivilian(target) then
            self:hitNPC()
        else
            local weapon = hit.weapon ~= Hits.unknown and hit.weapon or nil
            self:dealtDamage(targetFactor, hit.precise, weapon)
        end
    end

    if hit.finisher == true then
        self:startedFinisher(target, targetFactor)
    end

    -- Bleeding and quickhacks pay nothing by themselves, but their kills count.
    if hit.killingBlow and hit.byV then
        self:tookDown(target)
    end
end

function StylishCombat:scoreHitOnV(hit)
    if hit.stopped == true then
        return
    end

    if hit.byV and hit.type == gamedataAttackType.PressureWave then
        self:tookDamage(styleFallDamageFactor)
    else
        self:tookDamage(hit.byV and factorSelfDamage(1) or 1)
    end
end

function StylishCombat:scoreWeakSpot(part, hit)
    if hit == nil or part:IsPuppet() then
        return
    end

    local owner = part:GetOwner()

    if owner == nil or not owner:IsPuppet() or owner:IsDead() then
        return
    end

    hit.precise = true
    hit.killingBlow = false -- it was the part that broke
    self:scoreHit(owner, hit, factorTarget(owner))
end

function StylishCombat:wasDowned(target)
    return self.downed[idOf(target)] == true
end

-- Rank and percentage, for the log.
function StylishCombat:standing()
    return ("%d:%.1f"):format(self.styleRank.rank, self.styleRankPercentage)
end

-- Killed or knocked out. Each enemy pays once per fight.
function StylishCombat:tookDown(target)
    if target:IsPlayer() or isCivilian(target) then
        return
    end

    local id = idOf(target)

    if not self.downed[id] then
        self.downed[id] = true
        self:earn(atRank(takedownPay, self.styleRank.rank))
    end
end

-- Pays an aimed hit in full, however soon after the last one, once per enemy. The takedown
-- comes when the enemy dies, so a finisher is worth a headshot kill.
function StylishCombat:startedFinisher(target, factor)
    local id = idOf(target)

    if target:IsPlayer() or isCivilian(target) or self.finished[id] then
        return
    end

    self.finished[id] = true
    self.damagedAt[id] = self.clock -- the game may credit the kill to nobody
    self.finishing, self.finishingSince = id, self.clock
    self:earn(self:baseIncrease() * factor * preciseFactor)
    self.meter:hit()
end

function StylishCombat:endedFinisher(target)
    if self.finishing == idOf(target) then
        self.finishing = nil
    end
end

function StylishCombat:isFinishing()
    return self.finishing ~= nil and self.clock - self.finishingSince <= finisherLimit
end

-- Something other than V finished this enemy, or nothing says who did.
function StylishCombat:wentDown(target)
    local at = self.damagedAt[idOf(target)]

    if at ~= nil and self.clock - at <= wornDownDuration then
        self:tookDown(target)
    end
end

function StylishCombat:healed()
    self:reduceStyle(self:baseDecrease() * styleHealFactor)
end

function StylishCombat:tookDamage(factor)
    if self.sinceHurt < hurtInterval or self:isFinishing() then
        return
    end

    self.sinceHurt = 0
    self:reduceStyle(self:baseDecrease() * factor)
    self.meter:hurt()
end

-- Raises style, and keeps style from outside a fight from being forgotten for a while.
function StylishCombat:earn(amount)
    self.sinceEarned = 0
    self:increaseStyle(amount)
end

-- What repeating this weapon leaves of a hit's pay. share is how much of a hit this one
-- counts as. A hit whose weapon is unknown pays in full and leaves the count alone.
function StylishCombat:repetition(weapon, share)
    if weapon == nil then
        return 1
    end

    if weapon ~= self.lastWeapon then
        self.lastWeapon, self.sameWeaponHits = weapon, 0
    end

    self.sameWeaponHits = self.sameWeaponHits + share
    local left = 1 - repetitionStep * (self.sameWeaponHits - fullPayHits)
    return math.max(repetitionFloor, math.min(1, left))
end

function StylishCombat:dealtDamage(factor, precise, weapon)
    if self.sinceHit > 0 then
        local share = math.min(1, self.sinceHit / fullHitInterval)
        self.lastHitPay = self:baseIncrease() * factor * share * self:repetition(weapon, share)
        self.lastHitPrecise = precise
        self:earn(self.lastHitPay * (precise and preciseFactor or 1))
    elseif precise and not self.lastHitPrecise then
        -- Another pellet of the same blast, and the first one that was aimed.
        self.lastHitPrecise = true
        self:earn(self.lastHitPay * (preciseFactor - 1))
    end

    self.sinceHit = 0
    self.meter:hit()
end

function StylishCombat:hitNPC()
    local share = math.min(1, self.sinceCivilianHit / fullHitInterval)
    self.sinceCivilianHit = 0
    self:reduceStyle(atRank(civilianCost, self.styleRank.rank) * share)
end

function StylishCombat:baseIncrease()
    return atRank(hitPay, self.styleRank.rank)
end

function StylishCombat:baseDecrease()
    return atRank(hurtCost, self.styleRank.rank)
end

-- Ends the fight, with the closing message if there was one.
function StylishCombat:finish()
    if self:isActive() then
        GameHUD.ShowWarning(self.styleRank.message, styleEndMessageDuration)
    end

    self:reset()
end

function StylishCombat:hide()
    self.hidden = true
    self.sinceSearchCheck = 0
end

function StylishCombat:reset()
    self.hidden = false
    self.downed = {}
    self.damagedAt = {}
    self.finished, self.finishing = {}, nil
    self.lastWeapon, self.sameWeaponHits = nil, 0
    self:setActive(false)
    self:setDisplay(false)
    self:resetStyleMeter()
    self:resetRank()
end

function StylishCombat:setDisplay(value)
    self.displayStyleMeter = value
end

function StylishCombat:isDisplaying()
    return self.displayStyleMeter == true
end

function StylishCombat:setActive(value)
    self.active = value
end

function StylishCombat:isActive()
    return self.active == true
end

function StylishCombat:start()
    self.hidden = false
    self:setActive(true)
    self:setDisplay(not GameUI.IsScanner())
    self:setPaused(false)
end

function StylishCombat:baseTickReduction()
    return atRank(drainPerSecond, self.styleRank.rank)
end

function StylishCombat:tick(delta)
    if not self:isFinishing() then
        self:reduceStyle(delta * self:baseTickReduction())
    end

    if self.hidden then
        self:checkForSearch(delta)
    end
end

function StylishCombat:checkForSearch(delta)
    self.sinceSearchCheck = self.sinceSearchCheck + delta

    if self.sinceSearchCheck >= searchCheckInterval then
        self.sinceSearchCheck = 0

        if not Enemies.areSearching() then
            self:finish()
        end
    end
end

function StylishCombat:passTime(delta)
    self.clock = self.clock + delta
    self.sinceEarned = self.sinceEarned + delta
    self.sinceHit = self.sinceHit + delta
    self.sinceHurt = self.sinceHurt + delta
    self.sinceCivilianHit = self.sinceCivilianHit + delta
end

function StylishCombat:forgetOldStyle()
    if self.sinceEarned > openingStyleDuration then
        self:reset()
    end
end

function StylishCombat:setPaused(value)
    self.paused = value
end

function StylishCombat:isPaused()
    return self.paused == true
end

return StylishCombat.new()
