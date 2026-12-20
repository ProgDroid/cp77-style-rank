-- Temporary. Writes what the scoring saw to hits.log, to settle "Not known until it is
-- played" in docs/superpowers/specs/2026-12-20-headshots-and-balance-design.md.
-- Remove it, its calls in init.lua and its tests once that is done.

local HitLog = {}

local fileName = "hits.log"
local writeInterval = 1 -- seconds

local lines = {}
local clock, sinceWrite = 0, 0
local mode = "w" -- starts empty each time the mod loads, so that it cannot grow for ever
local broken = false

-- The answer of a method of the target, or ? when it has none or it fails.
local function ask(target, method)
    local ok, answer = pcall(function() return target[method](target) end)
    return ok and tostring(answer) or "?"
end

local function describe(target)
    local ok, id = pcall(function() return tostring(entEntity.GetEntityID(target).hash) end)
    local named, class = pcall(function() return target:GetClassName().value end)
    local parts = { "id=" .. (ok and id or "?"), "class=" .. (named and tostring(class) or "?") }

    for _, method in ipairs({ "IsDead", "IsIncapacitated", "IsHostile", "IsBoss", "IsCrowd", "IsVendor" }) do
        table.insert(parts, method .. "=" .. ask(target, method))
    end
    return table.concat(parts, " ")
end

-- source: hit, weakspot, reward or down. fields: name = value, written in name order.
function HitLog.add(source, target, fields)
    if broken then return end

    local names = {}
    for name in pairs(fields) do table.insert(names, name) end
    table.sort(names)

    local parts = { ("%.3f"):format(clock), source, describe(target) }
    for _, name in ipairs(names) do table.insert(parts, name .. "=" .. tostring(fields[name])) end
    table.insert(lines, table.concat(parts, " "))
end

local function write()
    local file = assert(io.open(fileName, mode))
    file:write(table.concat(lines, "\n"), "\n")
    file:close()
end

function HitLog.update(delta)
    clock, sinceWrite = clock + delta, sinceWrite + delta
    if broken or #lines == 0 or sinceWrite < writeInterval then return end

    local ok, reason = pcall(write)
    if not ok then
        broken = true
        print("[Style Rank] Cannot write " .. fileName .. ", so this session is not logged: " .. tostring(reason))
    end
    lines, sinceWrite, mode = {}, 0, "a"
end

return HitLog
