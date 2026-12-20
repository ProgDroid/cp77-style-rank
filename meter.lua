-- The look of the style meter: one big letter per rank that fills from the bottom.
-- It knows nothing about scoring; init.lua tells it what happened.
-- The design is docs/superpowers/specs/2026-12-20-meter-look-design.md.

local Meter = {}
Meter.__index = Meter

-- Letters sit in a box 100 wide and 140 high and are slanted when drawn. `loops` is
-- the contour, outline first and then holes. `pieces` is the same area cut into
-- convex parts, clockwise on screen, because that is all ImGui can fill.
Meter.glyphs = {
    D = {
        loops = {
            { { 0, 0 }, { 72, 0 }, { 100, 28 }, { 100, 112 }, { 72, 140 }, { 0, 140 } },
            { { 28, 28 }, { 60, 28 }, { 72, 40 }, { 72, 100 }, { 60, 112 }, { 28, 112 } },
        },
        pieces = {
            { { 0, 0 }, { 28, 28 }, { 28, 112 }, { 0, 140 } },
            { { 0, 0 }, { 72, 0 }, { 60, 28 }, { 28, 28 } },
            { { 72, 0 }, { 100, 28 }, { 72, 40 }, { 60, 28 } },
            { { 100, 28 }, { 100, 112 }, { 72, 100 }, { 72, 40 } },
            { { 100, 112 }, { 72, 140 }, { 60, 112 }, { 72, 100 } },
            { { 72, 140 }, { 0, 140 }, { 28, 112 }, { 60, 112 } },
        },
    },
    C = {
        loops = {
            {
                { 28, 0 }, { 100, 0 }, { 90, 28 }, { 40, 28 }, { 28, 40 }, { 28, 100 },
                { 40, 112 }, { 90, 112 }, { 100, 140 }, { 28, 140 }, { 0, 112 }, { 0, 28 },
            },
        },
        pieces = {
            { { 28, 0 }, { 100, 0 }, { 90, 28 }, { 40, 28 } },
            { { 28, 0 }, { 40, 28 }, { 28, 40 }, { 0, 28 } },
            { { 0, 28 }, { 28, 40 }, { 28, 100 }, { 0, 112 } },
            { { 0, 112 }, { 28, 100 }, { 40, 112 }, { 28, 140 } },
            { { 40, 112 }, { 90, 112 }, { 100, 140 }, { 28, 140 } },
        },
    },
    B = {
        loops = {
            {
                { 0, 0 }, { 70, 0 }, { 94, 24 }, { 94, 54 }, { 80, 70 }, { 100, 88 },
                { 100, 112 }, { 72, 140 }, { 0, 140 },
            },
            { { 28, 28 }, { 58, 28 }, { 66, 36 }, { 66, 50 }, { 58, 57 }, { 28, 57 } },
            { { 28, 83 }, { 62, 83 }, { 72, 92 }, { 72, 103 }, { 62, 112 }, { 28, 112 } },
        },
        pieces = {
            { { 0, 0 }, { 28, 0 }, { 28, 140 }, { 0, 140 } },
            { { 28, 0 }, { 70, 0 }, { 58, 28 }, { 28, 28 } },
            { { 70, 0 }, { 94, 24 }, { 66, 36 }, { 58, 28 } },
            { { 94, 24 }, { 94, 54 }, { 66, 50 }, { 66, 36 } },
            { { 94, 54 }, { 80, 70 }, { 58, 57 }, { 66, 50 } },
            { { 28, 57 }, { 58, 57 }, { 62, 83 }, { 28, 83 } },
            { { 58, 57 }, { 80, 70 }, { 62, 83 } },
            { { 80, 70 }, { 100, 88 }, { 72, 92 }, { 62, 83 } },
            { { 100, 88 }, { 100, 112 }, { 72, 103 }, { 72, 92 } },
            { { 100, 112 }, { 72, 140 }, { 62, 112 }, { 72, 103 } },
            { { 28, 112 }, { 62, 112 }, { 72, 140 }, { 28, 140 } },
        },
    },
    A = {
        loops = {
            {
                { 34, 0 }, { 66, 0 }, { 100, 140 }, { 71, 140 }, { 64, 110 }, { 36, 110 },
                { 29, 140 }, { 0, 140 },
            },
            { { 46, 44 }, { 54, 44 }, { 62, 84 }, { 38, 84 } },
        },
        pieces = {
            { { 34, 0 }, { 66, 0 }, { 54, 44 }, { 46, 44 } },
            { { 66, 0 }, { 100, 140 }, { 62, 84 }, { 54, 44 } },
            { { 100, 140 }, { 71, 140 }, { 64, 110 }, { 62, 84 } },
            { { 38, 84 }, { 62, 84 }, { 64, 110 }, { 36, 110 } },
            { { 34, 0 }, { 46, 44 }, { 38, 84 }, { 0, 140 } },
            { { 0, 140 }, { 38, 84 }, { 36, 110 }, { 29, 140 } },
        },
    },
    S = {
        loops = {
            {
                { 28, 0 }, { 100, 0 }, { 90, 28 }, { 40, 28 }, { 28, 40 }, { 28, 48 },
                { 38, 56 }, { 76, 56 }, { 100, 80 }, { 100, 112 }, { 72, 140 }, { 0, 140 },
                { 10, 112 }, { 60, 112 }, { 72, 100 }, { 72, 92 }, { 62, 84 }, { 24, 84 },
                { 0, 60 }, { 0, 28 },
            },
        },
        pieces = {
            { { 28, 0 }, { 100, 0 }, { 90, 28 }, { 40, 28 } },
            { { 28, 0 }, { 40, 28 }, { 28, 40 }, { 0, 28 } },
            { { 0, 28 }, { 28, 40 }, { 28, 48 }, { 0, 60 } },
            { { 0, 60 }, { 28, 48 }, { 38, 56 }, { 24, 84 } },
            { { 38, 56 }, { 76, 56 }, { 62, 84 }, { 24, 84 } },
            { { 76, 56 }, { 100, 80 }, { 72, 92 }, { 62, 84 } },
            { { 100, 80 }, { 100, 112 }, { 72, 100 }, { 72, 92 } },
            { { 100, 112 }, { 72, 140 }, { 60, 112 }, { 72, 100 } },
            { { 10, 112 }, { 60, 112 }, { 72, 140 }, { 0, 140 } },
        },
    },
}

-- How fast each effect fades, per second, from 1 to 0.
local slamFade = 2.6
local hitFade = 5
local shakeFade = 4

-- Calm time after a hit effect, so that automatic fire does not keep the letter torn.
local hitRest = 0.15

local hitTear = 0.45
local levelSpeed = 10

function Meter.new()
    local self = setmetatable({ time = 0 }, Meter)
    self:reset()
    return self
end

function Meter:reset()
    self.level = 0
    self:calm()
end

function Meter:calm()
    self.slam = 0
    self.hitFx = 0
    self.shake = 0
    self.rest = 0
end

function Meter:hit()
    if self.hitFx == 0 and self.rest == 0 then
        self.hitFx = 1
    end
end

function Meter:hurt()
    self.shake = 1
end

function Meter:rankUp()
    self.slam = 1
    self.level = 0
end

function Meter:rankDown()
    self.slam = 0
    self.level = 100
end

-- How torn apart the letter is, from 0 to 1.
function Meter:tear()
    return math.max(self.hitFx * hitTear, self.slam)
end

function Meter:update(dt, fill, visible)
    if not visible then
        self:calm()
        self.level = fill
        return
    end

    self.time = self.time + dt
    self.level = self.level + (fill - self.level) * math.min(1, dt * levelSpeed)
    self.slam = math.max(0, self.slam - dt * slamFade)
    self.shake = math.max(0, self.shake - dt * shakeFade)

    if self.hitFx > 0 then
        self.hitFx = math.max(0, self.hitFx - dt * hitFade)
        if self.hitFx == 0 then
            self.rest = hitRest
        end
    else
        self.rest = math.max(0, self.rest - dt)
    end
end

return Meter
