-- Reads how far down the game's quest text reaches, so that the meter can stay clear of
-- it. Measured in game on 2.51; see "The quest text" in docs/compatibility-2x.md.

local QuestTracker = {}

-- The game lays its interface out 2160 units high. The panel's own height leaves out
-- where it starts, so the text ends this far below the top of the screen plus that.
local layoutHeight = 2160
local panelOffset = 626

local controller
local reported = false

local function read()
    local panel = inkWidgetRef.Get(controller.questTrackerContainer).parentWidget
    return (panelOffset + panel:GetDesiredSize().Y) / layoutHeight
end

-- Call from onInit.
function QuestTracker.observe()
    local function found(self) controller = self end

    Observe("QuestTrackerGameController", "OnInitialize", found)
    -- The tracker is set up once per loaded game. After reloading the mods this finds it
    -- again, the next time a menu opens or closes.
    Observe("QuestTrackerGameController", "OnMenuUpdate", found)
    Observe("QuestTrackerGameController", "OnUninitialize", function() controller = nil end)
end

-- The bottom of the quest text as a share of screen height, or nil when unknown.
function QuestTracker.bottom()
    if controller == nil then return nil end

    local ok, result = pcall(read)
    if ok then return result end

    if not reported then
        reported = true
        print("[Style Rank] Cannot read the quest text, so the meter may cover it: " .. tostring(result))
    end
    return nil
end

return QuestTracker
