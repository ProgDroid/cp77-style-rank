-- Turns the game's hit event into plain facts, so that the scoring never deals with flags.
-- Most of them are only right once the game has worked the damage out: read the event after
-- DamagePipelineFinalized.

local Hits = {}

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
    local breach = data:HasFlag(hitFlag.BreachHit) -- a vulnerable spot the game highlights
    local weakspot = data:HasFlag(hitFlag.WeakspotHit)

    return {
        type = attackType,
        effect = attackType == gamedataAttackType.Effect, -- damage over time, quickhacks
        byV = byV,
        onV = onV,
        noDamage = data:HasFlag(hitFlag.DealNoDamage),
        -- The game does not flag these as harmless, it only takes their damage away.
        stopped = data:WasBlocked() or data:WasDeflectedAny(),
        headshot = headshot,
        breach = breach,
        weakspot = weakspot,
        precise = headshot or breach or weakspot,
        killingBlow = data:HasFlag(hitFlag.WasKillingBlow)
    }
end

return Hits
