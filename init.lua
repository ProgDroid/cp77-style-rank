local Enemies = require("enemies")
local GameHUD = require("cet-kit/GameHUD")
local GameUI = require("cet-kit/GameUI")
local Meter = require("meter")
local QuestTracker = require("quest_tracker")

local styleRankMax = 6

local basePercentageIncrease = 15
local basePercentageDecrease = 12
local baseTickReduction = 3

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
local styleHitNpcFactor = 1.25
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
    repetitionModifier = 1,
    sinceDealtDamage = 0,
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

        Observe('PlayerPuppet', 'OnHit', function(self, event)
            -- TODO check weapon type and add rate of fire modifier
            if self == nil or
                event == nil or
                event.attackData == nil or
                event.attackData:GetAttackType() == gamedataAttackType.Effect or
                event.attackData:GetInstigator() == nil then
                    return
            end

            local factor = 1

            if self:IsPlayer() then
                if event.attackData:GetInstigator():IsPlayer() then
                    -- Landing hits V with their own pressure wave. Whether it hurt
                    -- is not known yet, so DamagePipelineFinalized handles it.
                    if event.attackData:GetAttackType() == gamedataAttackType.PressureWave then
                        return
                    end

                    factor = factorSelfDamage(factor)
                end

                StylishCombat:tookDamage(factor)
            elseif event.attackData:GetInstigator():IsPlayer() then
                if self:IsDead() then
                    return
                end

                -- The crowd includes cops on patrol. The owner wants shooting them to cost
                -- style too (2026-12-20); cops who come after V are not crowd, and pay.
                if self:IsVendor() or self:IsCrowd() then
                    StylishCombat:hitNPC()
                    return
                end

                if not self:IsHostile() then
                    factor = factorSurprise(factor)
                end

                if self:IsBoss() then
                    factor = factorBoss(factor)
                end

                if self:IsIncapacitated() then
                    factor = factorExecution(factor)
                end

                StylishCombat:dealtDamage(factor)
            end
        end)

        -- By now the game has flagged the self-hits that cost no health, such as
        -- normal landings. A pressure wave without that flag is fall damage.
        ObserveAfter('ScriptedPuppet', 'DamagePipelineFinalized', function(self, event)
            if self == nil or
                event == nil or
                event.attackData == nil or
                event.attackData:GetAttackType() ~= gamedataAttackType.PressureWave or
                event.attackData:HasFlag(hitFlag.DealNoDamage) or
                event.attackData:GetInstigator() == nil then
                    return
            end

            if self:IsPlayer() and event.attackData:GetInstigator():IsPlayer() then
                StylishCombat:tookDamage(styleFallDamageFactor)
            end
        end)

        Observe('PlayerPuppet', 'OnHealthUpdateEvent', function(self, event)
            if self == nil or
                event == nil or
                event.healthDifference == nil or
                event.healthDifference <= 1 then -- Do not punish player for having passive healing
                    return
            end

            if entEntity.GetEntityID(self).hash == entEntity.GetEntityID(Game.GetPlayer()).hash then
                StylishCombat:healed()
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
        if not StylishCombat:isActive() then
            StylishCombat:forgetOldStyle(delta)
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
            GameHUD.ShowMessage(self.styleRank.title)
        else
            self.styleRankPercentage = 100
        end
    end
end

function StylishCombat:healed()
    self:reduceStyle(self:baseDecrease() * styleHealFactor)
end

function StylishCombat:tookDamage(factor)
    self:reduceStyle(self:baseDecrease() * factor)
    self.meter:hurt()
end

function StylishCombat:dealtDamage(factor)
    self.sinceDealtDamage = 0
    self:increaseStyle(self:baseIncrease() * factor)
    self.meter:hit()
end

function StylishCombat:hitNPC()
    self:reduceStyle(self:baseDecrease() * styleHitNpcFactor)
end

function StylishCombat:baseIncrease()
    return (basePercentageIncrease + styleRankMax - self.styleRank.rank)  * self.repetitionModifier
end

function StylishCombat:baseDecrease()
    return basePercentageDecrease + self.styleRank.rank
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
    return baseTickReduction + ((self.styleRank.rank / styleRankMax) * 10)
end

function StylishCombat:tick(delta)
    self:reduceStyle(delta * self:baseTickReduction())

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

function StylishCombat:forgetOldStyle(delta)
    self.sinceDealtDamage = self.sinceDealtDamage + delta

    if self.sinceDealtDamage > openingStyleDuration then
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
