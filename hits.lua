-- Turns the game's hit event into plain facts, so that the scoring never deals with flags.
-- Most of them are only right once the game has worked the damage out: read the event after
-- DamagePipelineFinalized.

local Hits = {}

-- What a call not yet seen working in CET gives when it fails: the hit still scores, and
-- the log shows the gap. Scoring only acts on true.
Hits.unknown = "?"

local function unseen(call)
    local ok, answer = pcall(call)
    if ok then return answer end
    return Hits.unknown
end

-- Tells weapons apart by their item, so that drawing one again is the same weapon; by the
-- entity when the item cannot be read. Nil when the attack has none: grenades are not
-- WeaponObjects, so the game sets no weapon on their attacks. Hits.unknown when it cannot
-- be read at all, so that the log tells the two apart.
local function weaponOf(data)
    local ok, weapon = pcall(function() return data:GetWeapon() end)
    if not ok then return Hits.unknown end
    if weapon == nil then return nil end

    local readable, item = pcall(function()
        local record = ItemID.GetTDBID(weapon:GetItemID())
        return ("item:%d:%d"):format(record.hash, record.length)
    end)
    if readable then return item end

    local found, entity = pcall(function() return "entity:" .. tostring(entEntity.GetEntityID(weapon).hash) end)
    if found then return entity end
    return Hits.unknown
end

-- What happened between V and target, or nil when V has no part in it or it is unreadable.
function Hits.read(target, event)
    local data = target ~= nil and event ~= nil and event.attackData or nil
    local instigator = data and data:GetInstigator()

    if instigator == nil then
        return nil
    end

    local byV, onV = instigator:IsPlayer(), target:IsPlayer()

    if not byV and not onV then
        return nil
    end

    local attackType = data:GetAttackType()
    local headshot = data:HasFlag(hitFlag.Headshot)
    local breach = unseen(function() return data:HasFlag(hitFlag.BreachHit) end) -- highlighted spots
    local weakspot = unseen(function() return data:HasFlag(hitFlag.WeakspotHit) end)

    return {
        type = attackType,
        effect = attackType == gamedataAttackType.Effect, -- damage over time, quickhacks
        byV = byV,
        onV = onV,
        noDamage = data:HasFlag(hitFlag.DealNoDamage),
        -- The game does not flag these as harmless, it only takes their damage away.
        stopped = unseen(function() return data:WasBlocked() or data:WasDeflectedAny() end),
        headshot = headshot,
        breach = breach,
        weakspot = weakspot,
        precise = headshot or breach == true or weakspot == true,
        killingBlow = data:HasFlag(hitFlag.WasKillingBlow),
        -- The first moment of a finisher. It does no damage; the enemy dies when the animation ends.
        finisher = unseen(function() return data:HasFlag(hitFlag.FinisherTriggered) end),
        weapon = weaponOf(data) -- a string key, Hits.unknown, or nil for none
    }
end

return Hits
