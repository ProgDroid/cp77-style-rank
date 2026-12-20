-- Tells whether enemies are still after V. The game reports a fight V won and a fight V
-- slipped out of the same way when V is crouched; see "Combat state" in
-- docs/compatibility-2x.md.

local Enemies = {}

local searchRange = 100 -- metres
local reported = false

local function isSearching(npc)
    if not npc:IsActive() or not npc:IsHostile() then
        return false
    end

    local state = npc:GetHighLevelStateFromBlackboard()
    return state == gamedataNPCHighLevelState.Alerted or state == gamedataNPCHighLevelState.Combat
end

local function read()
    for _, npc in ipairs(Game.GetPlayer():GetNPCsAroundObject(searchRange)) do
        if isSearching(npc) then return true end
    end
    return false
end

-- False when it cannot be read, so that the meter never outstays a fight.
function Enemies.areSearching()
    local ok, result = pcall(read)
    if ok then return result end

    if not reported then
        reported = true
        print("[Style Rank] Cannot read nearby enemies, so hiding ends the fight: " .. tostring(result))
    end
    return false
end

return Enemies
