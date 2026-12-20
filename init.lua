local GameHUD = require("cet-kit/GameHUD")
local GameUI = require("cet-kit/GameUI")

local styleRankMax = 6

local basePercentageIncrease = 15
local basePercentageDecrease = 12
local baseTickReduction = 3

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

local styleBackgroundColours = {
    "#000000", -- Dull
    "#0c1817", -- Competent
    "#256265", -- Badass
    "#411312", -- Amazing
    "#655519", -- Super
    "#655519", -- Shmoovin'
    "#655519", -- SMOKIN' SEXY STYLE
}

-- Every meter starts on the Dull pair, so the fill has to stand out from its
-- background there too, or the bar looks stuck until the first rank up.
local styleColours = {
    "#6b7c93", -- Dull
    "#3f8a87", -- Competent
    "#5ef6ff", -- Badass
    "#db433f", -- Amazing
    "#ffd740", -- Super
    "#ffe340", -- Shmoovin'
    "#fffc40", -- SMOKIN' SEXY STYLE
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
    message = styleMessages[1],
    background = styleBackgroundColours[1],
    colour = styleColours[1]
}

local StylishCombat = {
    description = "Stylish combat meter",
    active = false,
    displayStyleMeter = false,
    styleRankPercentage = 0,
    repetitionModifier = 1,
    styleRank = StyleRank,
    paused = false
}

-- CP Styling supplies the ImGui theming the meter is drawn with. It is a separate
-- mod, so it may simply not be installed; `enabled` keeps us dormant if so rather
-- than erroring on every frame.
local CPS
local enabled = false

function StylishCombat.new()
    registerForEvent("onInit", function ()
        local styling = GetMod("CPStyling")

        if styling == nil then
            print("[Style Rank] CP Styling is not installed, so Style Rank will stay disabled.")
            print("[Style Rank] See the Requirements section of the Style Rank README.")
            return
        end

        CPS = styling:New()
        enabled = true

        GameHUD.Initialize()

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
            if newState == 1 then
                GameHUD.ShowWarning(styleInitMessage, styleInitMessageDuration)
                StylishCombat:start()
            end

            if StylishCombat:isActive() and newState == 2 then
                GameHUD.ShowWarning(StylishCombat.styleRank.message, styleEndMessageDuration)
                StylishCombat:reset()
            end

            if newState ~= 1 then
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
        if not enabled or not StylishCombat:isDisplaying() then return end

        local screenWidth, screenHeight = GetDisplayResolution()
        local width  = 420 * (screenWidth / 3440)
        local height = 100 * (screenHeight / 1440)

        local positionX = screenWidth - (width * 1.20)
        local positionY = screenHeight * 0.85 * 0.5

        ImGui.SetNextWindowPos(positionX, positionY, ImGuiCond.Always)
        ImGui.SetNextWindowSize(width, height, ImGuiCond.Appearing)

        CPS:setThemeBegin()

        local windowFlags = ImGuiWindowFlags.NoResize
            + ImGuiWindowFlags.NoMove
            + ImGuiWindowFlags.NoTitleBar
            + ImGuiWindowFlags.NoScrollbar
            + ImGuiWindowFlags.NoBackground

        if ImGui.Begin("Style Ranking", true, windowFlags) then
            local fontScale = 2 + (StylishCombat.styleRank.rank * 0.2)
            ImGui.SetWindowFontScale(fontScale)

            local text = StylishCombat.styleRank.title

            local textSizeX, textSizeY = ImGui.CalcTextSize(text)

            height = height + textSizeY

            ImGui.SetCursorPos((width - textSizeX) * 0.5, 0)

            -- Label
            CPS.colorBegin("Text", 0xFF4CFFFF)

            ImGui.Text(text)

            CPS.colorEnd(1)

            CPS.styleBegin("FrameRounding", 13)

            CPS.colorBegin("FrameBg", StylishCombat.styleRank.background)
            CPS.colorBegin("PlotHistogram", StylishCombat.styleRank.colour)

            ImGui.SetCursorPos(0, ImGui.GetFontSize() * 1.6)

            ImGui.ProgressBar(StylishCombat.styleRankPercentage * 0.01, width, height - (ImGui.GetFontSize() * 1.6), "")

            -- count must match the number of pushes above
            CPS.colorEnd(2)
            CPS.styleEnd(1)

            ImGui.SetWindowFontScale(1)
        end

        ImGui.End()

        CPS:setThemeEnd()
    end)

    registerForEvent('onUpdate', function(delta)
        if enabled and StylishCombat:isActive() and not StylishCombat:isPaused() then
            StylishCombat:tick(delta)
        end
    end)

    return StylishCombat
end

function StylishCombat:setRankValues()
    self.styleRank.title = styleTitles[self.styleRank.rank + 1]
    self.styleRank.message = styleMessages[self.styleRank.rank + 1]
    self.styleRank.background = styleBackgroundColours[self.styleRank.rank + 1]
    self.styleRank.colour = styleColours[self.styleRank.rank + 1]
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
    self:setDisplay(false)
end

function StylishCombat:reduceStyle(amount)
    self.styleRankPercentage = self.styleRankPercentage - amount

    if self.styleRankPercentage < 0 then
        if self:previousRank() then
            self.styleRankPercentage = self.styleRankPercentage + 100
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
end

function StylishCombat:dealtDamage(factor)
    self:increaseStyle(self:baseIncrease() * factor)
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

function StylishCombat:reset()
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
    self:setActive(true)
    self:setDisplay(not GameUI.IsScanner())
    self:setPaused(false)
end

function StylishCombat:baseTickReduction()
    return baseTickReduction + ((self.styleRank.rank / styleRankMax) * 10)
end

function StylishCombat:tick(delta)
    self:reduceStyle(delta * self:baseTickReduction())
end

function StylishCombat:setPaused(value)
    self.paused = value
end

function StylishCombat:isPaused()
    return self.paused == true
end

return StylishCombat.new()
