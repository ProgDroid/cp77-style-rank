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

-- Everything below is in two units. Letter units are the 100 by 140 box above. Box
-- units are the space the meter is laid out in, 400 by 240, scaled by screen height.

local ranks = { "D", "C", "B", "A", "S", "SS", "SSS" }
local rankScales = { 1.15, 1.15, 1.15, 1.15, 1.15, 1.1, 1 }

local function rgb(hex)
    local function channel(i) return tonumber(hex:sub(i, i + 1), 16) / 255 end
    return { channel(2), channel(4), channel(6) }
end

local rankColours = {
    rgb("#8494aa"), -- D
    rgb("#3fb0a8"), -- C
    rgb("#5ef6ff"), -- B
    rgb("#ff4a45"), -- A
    rgb("#ffd740"), -- S
    rgb("#ffe340"), -- SS
    rgb("#fffc40"), -- SSS
}
local dark = rgb("#0d0d10")
local body = rgb("#23252c")
local white = rgb("#ffffff")
local ghostRed = rgb("#ff2a4a")
local ghostCyan = rgb("#00e5ff")

local boxWidth, boxHeight = 400, 240
local letterHeight, letterAdvance, letterSlant = 140, 88, 0.18
local letterCentre = 98

-- Where the meter goes, as shares of screen height, because the game's own interface
-- scales that way. It lines up with the right edge of the minimap, in the gap between
-- the quest text above and the button hints below.
local rightMargin = 0.07
local boxTop = 0.489

-- Long quest text pushes the meter down, but no further than this, where it would reach
-- the button hints. Past that it moves to the left of the quest text.
local lowestBoxTop = 0.524
local besideMargin = 0.385
local outlineWidth = 6
local titleTop, titleSize = 187, 38
local sliceCount = 9
local tornFrom = 0.03

local function slanted(point)
    return { point[1] + (letterHeight - point[2]) * letterSlant, point[2] }
end

-- Unit normal of the edge from a to b, on the left of the way it runs. On a clockwise
-- shape that is the outside.
local function normal(a, b)
    local dx, dy = b[1] - a[1], b[2] - a[2]
    local length = math.sqrt(dx * dx + dy * dy)
    return dy / length, -dx / length
end

-- For each corner, how far it moves when every edge is pushed out by one unit.
local function corners(points)
    local result = {}
    for i, p in ipairs(points) do
        local ax, ay = normal(points[(i - 2) % #points + 1], p)
        local bx, by = normal(p, points[i % #points + 1])
        local s = 1 / (1 + ax * bx + ay * by)
        result[i] = { (ax + bx) * s, (ay + by) * s, outward = ax * by - ay * bx > 0 }
    end
    return result
end

-- Pieces are pushed out by half a pixel when drawn, to close the hairlines between
-- them. A sharp corner would go much further than that, so it is held back.
local function pushable(points)
    local push = corners(points)
    for _, c in ipairs(push) do
        local length = math.sqrt(c[1] * c[1] + c[2] * c[2])
        if length > 2 then
            c[1], c[2] = c[1] * 2 / length, c[2] * 2 / length
        end
    end
    return { points = points, push = push }
end

-- The dark outline: a strip along every edge and a wedge at every outward corner.
-- Both reach into the letter, which is drawn on top, so that they overlap.
local function addOutline(loop, parts)
    local points = {}
    for i, p in ipairs(loop) do points[i] = slanted(p) end
    local moves = corners(points)
    for i, a in ipairs(points) do
        local b = points[i % #points + 1]
        local nx, ny = normal(a, b)
        local ox, oy = nx * outlineWidth, ny * outlineWidth
        local ix, iy = nx * 4, ny * 4
        local ex, ey = -ny * 0.6, nx * 0.6
        parts[#parts + 1] = pushable({
            { a[1] + ox - ex, a[2] + oy - ey }, { b[1] + ox + ex, b[2] + oy + ey },
            { b[1] - ix + ex, b[2] - iy + ey }, { a[1] - ix - ex, a[2] - iy - ey },
        })
        if moves[i].outward then
            local px, py = normal(points[(i - 2) % #points + 1], a)
            local mx, my = moves[i][1], moves[i][2]
            parts[#parts + 1] = pushable({
                { a[1] - mx, a[2] - my },
                { a[1] + px * outlineWidth, a[2] + py * outlineWidth },
                { a[1] + mx * outlineWidth, a[2] + my * outlineWidth },
                { a[1] + ox, a[2] + oy },
            })
        end
    end
end

local shapes = {}
for ch, glyph in pairs(Meter.glyphs) do
    local shape = { pieces = {}, outline = {}, lines = {} }
    for _, piece in ipairs(glyph.pieces) do
        local points = {}
        for i, p in ipairs(piece) do points[i] = slanted(p) end
        shape.pieces[#shape.pieces + 1] = pushable(points)
    end
    for l, loop in ipairs(glyph.loops) do
        local around = loop
        if l > 1 then
            -- Holes run the other way, so that their outside is the hole.
            around = {}
            for i = #loop, 1, -1 do around[#around + 1] = loop[i] end
        end
        addOutline(around, shape.outline)
        for i, p in ipairs(loop) do
            shape.lines[#shape.lines + 1] = { slanted(p), slanted(loop[i % #loop + 1]) }
        end
    end
    shape.reach = 0
    for _, part in ipairs(shape.outline) do
        for _, p in ipairs(part.points) do shape.reach = math.max(shape.reach, p[1]) end
    end
    shapes[ch] = shape
end

-- From the left of the first letter to the right tip of the last one's outline.
local function widthOf(rank)
    local letters = ranks[rank + 1]
    return letterAdvance * (#letters - 1) + shapes[letters:sub(-1)].reach
end

-- `questBottom` is where the quest text ends, as a share of screen height, if known.
local function box(screenWidth, screenHeight, questBottom)
    local unit = screenHeight / 1440 * 1.35
    local margin, top = rightMargin, math.max(boxTop, questBottom or 0)
    if top > lowestBoxTop then
        margin, top = besideMargin, boxTop
    end
    return screenWidth - margin * screenHeight - boxWidth * unit, top * screenHeight, unit
end

-- Where letters of this size sit: their left and top in pixels. The right edge stays
-- put, so a slam grows away from the edge of the screen.
local function place(rank, scale, left, top, unit)
    return left + (boxWidth - widthOf(rank) * scale) * unit,
        top + (letterCentre - letterHeight * scale / 2) * unit
end

-- The letters at rest: their left and top in pixels, and pixels per letter unit.
function Meter.layout(rank, screenWidth, screenHeight)
    local left, top, unit = box(screenWidth, screenHeight)
    local scale = rankScales[rank + 1]
    local x, y = place(rank, scale, left, top, unit)
    return x, y, scale * unit
end

-- The same number always gives the same "random" value from 0 to 1.
local function noise(n)
    local v = math.sin(n * 127.1) * 43758.5
    return v - math.floor(v)
end

local function tint(c, alpha)
    return ImGui.GetColorU32(c[1], c[2], c[3], alpha or 1)
end

local function blend(a, b, amount)
    return {
        a[1] + (b[1] - a[1]) * amount,
        a[2] + (b[2] - a[2]) * amount,
        a[3] + (b[3] - a[3]) * amount,
    }
end

-- Clips pushed and not popped yet, so that a drawing error can put them back.
local openClips = 0

local function pushClip(...)
    ImGui.PushClipRect(...)
    openClips = openClips + 1
end

local function popClip()
    ImGui.PopClipRect()
    openClips = openClips - 1
end

-- Fills letter parts at x, y, skipping those outside the rows from top to bottom.
local function fill(list, parts, x, y, scale, push, colour, top, bottom)
    for _, part in ipairs(parts) do
        local p, m = part.points, part.push
        local x1, y1 = x + p[1][1] * scale + m[1][1] * push, y + p[1][2] * scale + m[1][2] * push
        local x2, y2 = x + p[2][1] * scale + m[2][1] * push, y + p[2][2] * scale + m[2][2] * push
        local x3, y3 = x + p[3][1] * scale + m[3][1] * push, y + p[3][2] * scale + m[3][2] * push
        if p[4] then
            local x4, y4 = x + p[4][1] * scale + m[4][1] * push, y + p[4][2] * scale + m[4][2] * push
            if math.max(y1, y2, y3, y4) >= top and math.min(y1, y2, y3, y4) <= bottom then
                ImGui.ImDrawListAddQuadFilled(list, x1, y1, x2, y2, x3, y3, x4, y4, colour)
            end
        elseif math.max(y1, y2, y3) >= top and math.min(y1, y2, y3) <= bottom then
            ImGui.ImDrawListAddTriangleFilled(list, x1, y1, x2, y2, x3, y3, colour)
        end
    end
end

-- The bars that fly in behind a slam.
local function drawStreaks(list, slam, colour, left, top, unit)
    local streak = tint(colour, slam * 0.7)
    for i = 0, 6 do
        local x = left + (-10 + noise(i + 1) * 60 - (1 - slam) * 80) * unit
        local y = top + (22 + i * 24) * unit
        local w = (400 * slam * (0.4 + noise(i + 9) * 0.6) + 40) * unit
        local h = (3 + noise(i + 4) * 6) * unit
        local s = 8 * unit
        ImGui.ImDrawListAddQuadFilled(list, x + s, y, x + w + s, y, x + w, y + h, x, y + h, streak)
    end
end

function Meter:drawLetters(list, rank, left, top, unit, screenWidth, screenHeight)
    local letters, rankColour = ranks[rank + 1], rankColours[rank + 1]
    local tear = self:tear()

    if self.slam > 0 then
        drawStreaks(list, self.slam, rankColour, left, top, unit)
    end

    local size = rankScales[rank + 1] * (1 + self.slam ^ 3 * 0.9 + self.hitFx * 0.04)
    local x, y = place(rank, size, left, top, unit)
    x = x + self.shake * 6 * math.sin(self.time * 70) * unit
    local scale = size * unit
    local height = letterHeight * scale

    local flash = math.max(
        self.slam > 0.55 and self.slam or 0,
        self.hitFx > 0.6 and self.hitFx * 0.35 or 0)
    local darkTint, whiteTint, lineTint = tint(dark), tint(white), tint(rankColour)
    local bodyTint = tint(blend(body, white, flash))
    local fillTint = tint(blend(rankColour, white, flash))

    local level = y + height * (1 - self.level / 100)
    local levelEnd = level + 4 * unit

    -- One letter at `at`, limited to the rows from `from` to `to`.
    local function letter(shape, at, from, to)
        fill(list, shape.outline, at, y, scale, 0, darkTint, from, to)
        fill(list, shape.pieces, at, y, scale, 0.5, bodyTint, from, to)
        if self.level > 0.5 and level < to then
            pushClip(0, level, screenWidth, screenHeight, true)
            fill(list, shape.pieces, at, y, scale, 0.5, fillTint, math.max(from, level), to)
            popClip()
            if levelEnd > from then
                pushClip(0, level, screenWidth, levelEnd, true)
                fill(list, shape.pieces, at, y, scale, 0.5, whiteTint, math.max(from, level), math.min(to, levelEnd))
                popClip()
            end
        end
        for _, line in ipairs(shape.lines) do
            local a, b = line[1], line[2]
            local ay, by = y + a[2] * scale, y + b[2] * scale
            if math.max(ay, by) + unit >= from and math.min(ay, by) - unit <= to then
                ImGui.ImDrawListAddLine(list, at + a[1] * scale, ay, at + b[1] * scale, by, lineTint, 2 * unit)
            end
        end
    end

    if tear < tornFrom then
        for i = 1, #letters do
            letter(shapes[letters:sub(i, i)], x + (i - 1) * letterAdvance * scale, 0, screenHeight)
        end
        return
    end

    -- Torn: the same letters in slices, each slid sideways, with a ghost on either side.
    -- The ghosts start at the edge of the dark outline, which would hide them otherwise.
    local ghost = 6.2 * scale + tear * 16 * unit
    local redTint, cyanTint = tint(ghostRed), tint(ghostCyan)
    local sliceHeight = (height + 24 * unit) / sliceCount
    local jitter = math.floor(self.time * 24)
    for slice = 0, sliceCount - 1 do
        local from = y - 12 * unit + slice * sliceHeight
        local to = from + sliceHeight
        local slid = x + (noise(slice * 3.3 + jitter) - 0.5) * tear * 70 * unit
        pushClip(0, from, screenWidth, to, true)
        for i = 1, #letters do
            local at = slid + (i - 1) * letterAdvance * scale
            local pieces = shapes[letters:sub(i, i)].pieces
            fill(list, pieces, at - ghost, y, scale, 0.5, redTint, from, to)
            fill(list, pieces, at + ghost, y, scale, 0.5, cyanTint, from, to)
        end
        for i = 1, #letters do
            letter(shapes[letters:sub(i, i)], slid + (i - 1) * letterAdvance * scale, from, to)
        end
        popClip()
    end
end

function Meter:drawTitle(list, title, left, top, unit)
    local size = titleSize * unit
    local textWidth = ImGui.CalcTextSize(title) * size / ImGui.GetFontSize()
    local x = left + boxWidth * unit - textWidth
    local y = top + titleTop * unit
    local tear = self:tear()

    if tear < tornFrom then
        ImGui.ImDrawListAddText(list, size, x + 2 * unit, y + 2 * unit, tint(dark), title)
    else
        local apart = tear * 9 * unit
        ImGui.ImDrawListAddText(list, size, x - apart, y, tint(ghostRed), title)
        ImGui.ImDrawListAddText(list, size, x + apart, y, tint(ghostCyan), title)
    end
    ImGui.ImDrawListAddText(list, size, x, y, tint(white), title)
end

-- Draws the whole meter; call it from onDraw. `rank` runs from 0 to 6, and
-- `questBottom` is as for `box`.
function Meter:draw(rank, title, questBottom)
    local screenWidth, screenHeight = GetDisplayResolution()
    local left, top, unit = box(screenWidth, screenHeight, questBottom)

    ImGui.SetNextWindowPos(left, top, ImGuiCond.Always)
    ImGui.SetNextWindowSize(boxWidth * unit, boxHeight * unit, ImGuiCond.Always)

    -- These are added up, so no two may share a bit: NoInputs already holds NoNav.
    local flags = ImGuiWindowFlags.NoDecoration
        + ImGuiWindowFlags.NoBackground
        + ImGuiWindowFlags.NoInputs
        + ImGuiWindowFlags.NoSavedSettings
        + ImGuiWindowFlags.NoFocusOnAppearing
        + ImGuiWindowFlags.NoBringToFrontOnFocus
        + ImGuiWindowFlags.NoMove

    if ImGui.Begin("Style Rank", flags) then
        local ok, reason = pcall(function()
            local list = ImGui.GetWindowDrawList()
            -- A slam is bigger than the window, so clip to the screen instead.
            pushClip(0, 0, screenWidth, screenHeight, false)
            self:drawLetters(list, rank, left, top, unit, screenWidth, screenHeight)
            self:drawTitle(list, title, left, top, unit)
            popClip()
        end)

        -- A clip or window left open would spoil what other mods draw after this one.
        while openClips > 0 do popClip() end

        if not ok and not self.reported then
            self.reported = true
            print("[Style Rank] Cannot draw the meter: " .. tostring(reason))
        end
    end
    ImGui.End()
end

return Meter
