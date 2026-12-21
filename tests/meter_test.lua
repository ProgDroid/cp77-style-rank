local Meter = require("meter")
local stub = require("tests/imgui_stub")

local FRAME = 1 / 60
local tests = {}

local function run(meter, seconds, fill)
    for _ = 1, math.floor(seconds / FRAME + 0.5) do
        meter:update(FRAME, fill, true)
    end
end

-- Even-odd rule over all loops, so a hole counts as outside.
local function insideLoops(loops, x, y)
    local inside = false
    for _, loop in ipairs(loops) do
        local j = #loop
        for i = 1, #loop do
            local a, b = loop[i], loop[j]
            if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then
                inside = not inside
            end
            j = i
        end
    end
    return inside
end

-- Positive for a clockwise turn on screen, where y points down.
local function turn(a, b, c)
    return (b[1] - a[1]) * (c[2] - b[2]) - (b[2] - a[2]) * (c[1] - b[1])
end

local LETTERS = { "D", "C", "B", "A", "S" }

function tests.pieces_cover_the_letter()
    for _, ch in ipairs(LETTERS) do
        local glyph = Meter.glyphs[ch]
        local seen = { [true] = 0, [false] = 0 }
        for x = 1.3, 100, 2.5 do
            for y = 0.7, 140, 2.5 do
                local want = insideLoops(glyph.loops, x, y)
                local got = false
                for _, piece in ipairs(glyph.pieces) do
                    got = got or insideLoops({ piece }, x, y)
                end
                seen[want] = seen[want] + 1
                assert(got == want, ("%s differs at %.1f, %.1f"):format(ch, x, y))
            end
        end
        assert(seen[true] > 100 and seen[false] > 100, ch .. ": the grid missed the letter")
    end
end

function tests.pieces_are_convex_and_clockwise()
    for _, ch in ipairs(LETTERS) do
        for p, piece in ipairs(Meter.glyphs[ch].pieces) do
            local n = #piece
            assert(n == 3 or n == 4, ("%s piece %d has %d points"):format(ch, p, n))
            for i = 1, n do
                assert(turn(piece[i], piece[i % n + 1], piece[(i + 1) % n + 1]) > 0,
                    ("%s piece %d turns the wrong way at point %d"):format(ch, p, i))
            end
        end
    end
end

function tests.slam_settles()
    local meter = Meter.new()
    meter.level = 80
    meter:rankUp()
    assert(meter.slam == 1 and meter.level == 0)
    run(meter, 0.2, 0)
    assert(meter.slam > 0)
    run(meter, 0.3, 0)
    assert(meter.slam == 0)
end

function tests.hit_settles()
    local meter = Meter.new()
    meter:hit()
    assert(meter.hitFx == 1 and meter:tear() == 0.45)
    run(meter, 0.25, 0)
    assert(meter.hitFx == 0)
end

function tests.hurt_does_not_tear()
    local meter = Meter.new()
    meter:hurt()
    assert(meter.shake == 1 and meter:tear() == 0)
    run(meter, 0.3, 0)
    assert(meter.shake == 0)
end

function tests.rank_down_has_no_slam()
    local meter = Meter.new()
    meter:rankUp()
    meter:rankDown()
    assert(meter.slam == 0 and meter.level == 100)
end

function tests.rapid_hits_leave_calm_frames()
    for _, rate in ipairs({ 5, 10, 15, 20 }) do
        local meter = Meter.new()
        local calm, torn, untilHit = 0, 0, 0
        for _ = 1, 240 do
            untilHit = untilHit - FRAME
            if untilHit <= 0 then
                meter:hit()
                untilHit = untilHit + 1 / rate
            end
            if meter:tear() < 0.03 then calm = calm + 1 else torn = torn + 1 end
            meter:update(FRAME, 0, true)
        end
        assert(calm >= 0.4 * 240, ("%d hits a second: only %d calm frames of 240"):format(rate, calm))
        assert(torn >= 0.3 * 240, ("%d hits a second: only %d torn frames of 240"):format(rate, torn))
    end
end

function tests.rank_up_ignores_the_rest()
    local meter = Meter.new()
    meter:hit()
    run(meter, 0.25, 0)
    meter:rankUp()
    assert(meter:tear() == 1)
end

function tests.level_glides()
    local meter = Meter.new()
    meter:update(FRAME, 50, true)
    assert(meter.level > 0 and meter.level < 50)
    run(meter, 1, 50)
    assert(math.abs(meter.level - 50) < 0.1)
end

function tests.long_frame()
    local meter = Meter.new()
    meter:rankUp()
    meter:hit()
    meter:hurt()
    meter:update(5, 50, true)
    assert(meter.level == 50)
    assert(meter.slam == 0 and meter.hitFx == 0 and meter.shake == 0)
end

function tests.hidden_meter_drops_effects()
    local meter = Meter.new()
    meter:rankUp()
    meter:hurt()
    meter:update(0.016, 40, false)
    assert(meter:tear() == 0 and meter.shake == 0 and meter.level == 40)
end

function tests.reset_clears_everything()
    local meter = Meter.new()
    meter:rankUp()
    meter:hit()
    meter:hurt()
    meter:update(FRAME, 60, true)
    meter:reset()
    assert(meter.level == 0 and meter:tear() == 0 and meter.shake == 0)
    meter:hit()
    assert(meter.hitFx == 1, "a new fight starts without a rest")
end

local TITLES = { "Dull", "Competent", "Badass", "Amazing", "Super", "Shmoovin'", "SMOKIN' SEXY STYLE" }
local COLOURS = { "#8494aa", "#3fb0a8", "#5ef6ff", "#ff4a45", "#ffd740", "#ffe340", "#fffc40" }
local SCREENS = { { 3440, 1440 }, { 2560, 1440 }, { 1920, 1080 }, { 1280, 800 } }
local BODY, DARK = stub.colour("#23252c"), stub.colour("#0d0d10")
local WHITE = stub.colour("#ffffff")
local RED, CYAN = stub.colour("#ff2a4a"), stub.colour("#00e5ff")

local function draw(meter, rank, screen, questBottom)
    screen = screen or SCREENS[1]
    local record
    ImGui, record = stub.new()
    ImGuiWindowFlags, ImGuiCond = stub.windowFlags, stub.cond
    GetDisplayResolution = function() return screen[1], screen[2] end
    meter:draw(rank, TITLES[rank + 1], questBottom)
    return record
end

local function count(record, colour, kind)
    local n = 0
    for _, shape in ipairs(record.shapes) do
        if shape.colour == colour and (kind == nil or shape.kind == kind) then n = n + 1 end
    end
    return n
end

-- Left, top, right and bottom of the filled shapes of one colour.
local function bounds(shapes, colour)
    local l, t, r, b = math.huge, math.huge, -math.huge, -math.huge
    for _, shape in ipairs(shapes) do
        if shape.colour == colour and (shape.kind == "quad" or shape.kind == "triangle") then
            for _, p in ipairs(shape.points) do
                l, t, r, b = math.min(l, p[1]), math.min(t, p[2]), math.max(r, p[1]), math.max(b, p[2])
            end
        end
    end
    return l, t, r, b
end

function tests.resting_meter_is_on_screen()
    for _, screen in ipairs(SCREENS) do
        for rank = 0, 6 do
            local meter = Meter.new()
            meter.level = 60
            for _, shape in ipairs(draw(meter, rank, screen).shapes) do
                for _, p in ipairs(shape.points) do
                    local right, bottom = p[1] + (shape.width or 0), p[2] + (shape.size or 0)
                    assert(p[1] >= 0 and p[2] >= 0 and right <= screen[1] and bottom <= screen[2],
                        ("rank %d leaves a %dx%d screen"):format(rank, screen[1], screen[2]))
                end
            end
        end
    end
end

-- Measured on a screenshot of the game's own interface, as shares of screen height:
-- the minimap ends 0.07 from the right, the quest text reached down to 0.40 with room
-- to grow, and the button hints start at 0.78.
function tests.lines_up_with_the_minimap()
    for _, screen in ipairs(SCREENS) do
        for rank = 0, 6 do
            local shapes = draw(Meter.new(), rank, screen).shapes
            local line = screen[1] - 0.07 * screen[2]
            local _, _, right = bounds(shapes, DARK)
            assert(math.abs(right - line) < 1, ("rank %d ends at %.1f, not %.1f"):format(rank, right, line))
            local title = shapes[#shapes]
            assert(title.kind == "text" and math.abs(title.points[1][1] + title.width - line) < 1)
        end
    end
end

function tests.stays_clear_of_quest_and_buttons()
    for _, screen in ipairs(SCREENS) do
        for rank = 0, 6 do
            local shapes = draw(Meter.new(), rank, screen).shapes
            local _, top = bounds(shapes, DARK)
            local title = shapes[#shapes]
            assert(top >= 0.49 * screen[2], ("rank %d starts at %.2f"):format(rank, top / screen[2]))
            assert(title.points[1][2] + title.size <= 0.71 * screen[2])
        end
    end
end

-- Two lines of quest text end at 0.417, as measured in game.
function tests.short_quest_text_does_not_move_it()
    local function place(questBottom)
        local left, top, right = bounds(draw(Meter.new(), 3, SCREENS[1], questBottom).shapes, DARK)
        return ("%.2f %.2f %.2f"):format(left, top, right)
    end
    assert(place(0.417) == place(nil))
end

function tests.longer_quest_text_pushes_it_down()
    for _, screen in ipairs(SCREENS) do
        for rank = 0, 6 do
            local shapes = draw(Meter.new(), rank, screen, 0.515).shapes
            local _, top, right = bounds(shapes, DARK)
            local title = shapes[#shapes]
            assert(top >= 0.515 * screen[2], "covers the quest text")
            assert(math.abs(right - (screen[1] - 0.07 * screen[2])) < 1, "left the minimap's line")
            assert(title.points[1][2] + title.size <= 0.74 * screen[2], "covers the button hints")
        end
    end
end

-- The quest text starts 0.366 from the right of the screen.
function tests.very_long_quest_text_moves_it_beside()
    for _, screen in ipairs(SCREENS) do
        for rank = 0, 6 do
            local left, top, right = bounds(draw(Meter.new(), rank, screen, 0.6).shapes, DARK)
            assert(right <= screen[1] - 0.366 * screen[2], "still in the quest text's column")
            assert(left > screen[1] / 2 and top > 0.48 * screen[2])
        end
    end
end

function tests.slam_stays_on_screen()
    for _, screen in ipairs(SCREENS) do
        for rank = 1, 6 do
            for time = 0, 2, 0.25 do
                local meter = Meter.new()
                meter.time = time
                meter:rankUp()
                local _, _, right = bounds(draw(meter, rank, screen).shapes, DARK)
                assert(right <= screen[1], ("rank %d slams %.0f px off the screen"):format(rank, right - screen[1]))
            end
        end
    end
end

function tests.size_follows_screen_height()
    local function height(screen)
        local _, top, _, bottom = bounds(draw(Meter.new(), 4, screen).shapes, BODY)
        return bottom - top
    end
    assert(math.abs(height({ 3440, 1440 }) - height({ 2560, 1440 })) < 0.01)
end

function tests.shape_does_not_stretch()
    local function ratio(screen)
        local l, t, r, b = bounds(draw(Meter.new(), 4, screen).shapes, BODY)
        return (r - l) / (b - t)
    end
    local wide, narrow = ratio({ 3440, 1440 }), ratio({ 1280, 800 })
    assert(math.abs(wide / narrow - 1) < 0.01, ("%.3f against %.3f"):format(wide, narrow))
end

function tests.pushes_match_pops()
    for rank = 0, 6 do
        for _, effect in ipairs({ "none", "rankUp", "hit", "hurt" }) do
            local meter = Meter.new()
            if effect ~= "none" then meter[effect](meter) end
            meter.level = 50
            local record = draw(meter, rank)
            assert(record.windows == 1 and record.openWindows == 0 and #record.clips == 0)
            assert(#record.shapes >= 20, ("rank %d, %s: only %d shapes"):format(rank, effect, #record.shapes))
        end
    end
end

function tests.window_flags_do_not_overlap()
    local f = stub.windowFlags
    local want = bit.bor(f.NoDecoration, f.NoBackground, f.NoInputs, f.NoNav, f.NoSavedSettings,
        f.NoFocusOnAppearing, f.NoBringToFrontOnFocus, f.NoMove)
    assert(draw(Meter.new(), 0).flags == want, "flags that share bits cannot be added up")
end

function tests.ghosts_only_when_torn()
    local meter = Meter.new()
    local record = draw(meter, 4)
    assert(count(record, RED) == 0 and count(record, CYAN) == 0, "ghosts at rest")
    meter:hurt()
    record = draw(meter, 4)
    assert(count(record, RED) == 0 and count(record, CYAN) == 0, "ghosts when hurt")
    for _, effect in ipairs({ "hit", "rankUp" }) do
        meter = Meter.new()
        meter[effect](meter)
        record = draw(meter, 4)
        assert(count(record, RED, "quad") > 0 and count(record, CYAN, "quad") > 0, "no ghosts on " .. effect)
        assert(count(record, RED, "text") == 1 and count(record, CYAN, "text") == 1)
    end
end

function tests.ghosts_show_past_the_outline()
    local meter = Meter.new()
    meter.hitFx = 0.5
    local bands = {}
    for _, shape in ipairs(draw(meter, 4).shapes) do
        local top = shape.clip[2]
        bands[top] = bands[top] or {}
        table.insert(bands[top], shape)
    end
    local unit, k, checked = 1.35, 1.15 * (1 + 0.5 * 0.04), 0
    for _, shapes in pairs(bands) do
        local _, _, ghost = bounds(shapes, CYAN)
        local _, _, body = bounds(shapes, BODY)
        if ghost > -math.huge and body > -math.huge then
            local past = (ghost - body) / unit - 6 * k * math.sqrt(1 + 0.18 ^ 2)
            assert(past >= 2, ("only %.1f units past the outline"):format(past))
            checked = checked + 1
        end
    end
    assert(checked == 9, checked .. " bands had both a ghost and a letter")
end

-- The slanted outer loop, pushed out with mitred corners.
local function offsetLoop(loop, distance)
    local points, result = {}, {}
    for i, p in ipairs(loop) do points[i] = { p[1] + (140 - p[2]) * 0.18, p[2] } end
    local function normal(a, b)
        local dx, dy = b[1] - a[1], b[2] - a[2]
        local length = math.sqrt(dx * dx + dy * dy)
        return dy / length, -dx / length
    end
    for i, p in ipairs(points) do
        local ax, ay = normal(points[(i - 2) % #points + 1], p)
        local bx, by = normal(p, points[i % #points + 1])
        local s = distance / (1 + ax * bx + ay * by)
        result[i] = { p[1] + (ax + bx) * s, p[2] + (ay + by) * s }
    end
    return result
end

function tests.outline_has_no_spikes()
    for rank, ch in pairs({ [0] = "D", "C", "B", "A", "S" }) do
        local x, y, scale = Meter.layout(rank, 3440, 1440)
        local loop = Meter.glyphs[ch].loops[1]
        local most, least = offsetLoop(loop, 6.05), offsetLoop(loop, 5.9)
        local outline = {}
        for _, shape in ipairs(draw(Meter.new(), rank).shapes) do
            if shape.colour == DARK and shape.kind == "quad" then
                local points = {}
                for i, p in ipairs(shape.points) do
                    points[i] = { (p[1] - x) / scale, (p[2] - y) / scale }
                    assert(insideLoops({ most }, points[i][1], points[i][2]),
                        ("%s spikes out at %.1f, %.1f"):format(ch, points[i][1], points[i][2]))
                end
                outline[#outline + 1] = points
            end
        end
        for _, p in ipairs(least) do
            local covered = false
            for _, quad in ipairs(outline) do covered = covered or insideLoops({ quad }, p[1], p[2]) end
            assert(covered, ("%s has a gap in its outline at %.1f, %.1f"):format(ch, p[1], p[2]))
        end
    end
end

function tests.fill_follows_level()
    local red = stub.colour(COLOURS[4])
    local _, y, scale = Meter.layout(3, 3440, 1440)
    for _, level in ipairs({ 25, 75 }) do
        local meter = Meter.new()
        meter.level = level
        local seen = 0
        for _, shape in ipairs(draw(meter, 3).shapes) do
            if shape.colour == red and shape.kind ~= "line" then
                local want = y + 140 * scale * (1 - level / 100)
                assert(math.abs(shape.clip[2] - want) < 0.01, "filled to the wrong height")
                seen = seen + 1
            end
        end
        assert(seen > 0, "nothing was filled")
    end
    local empty = draw(Meter.new(), 3)
    assert(count(empty, red) == count(empty, red, "line"), "an empty letter has fill")
end

function tests.every_rank_has_its_colour()
    for rank = 0, 6 do
        local meter = Meter.new()
        meter.level = 50
        assert(count(draw(meter, rank), stub.colour(COLOURS[rank + 1]), "quad") > 0, "rank " .. rank)
    end
end

function tests.a_torn_letter_is_not_see_through()
    local meter = Meter.new()
    meter:hit()
    for _, shape in ipairs(draw(meter, 6).shapes) do
        assert(stub.alpha(shape.colour) == 255)
    end
end

function tests.hurt_shakes_the_letter()
    local meter = Meter.new()
    meter.time = 0.02
    local still = bounds(draw(meter, 4).shapes, BODY)
    meter:hurt()
    local shaken = bounds(draw(meter, 4).shapes, BODY)
    assert(math.abs(shaken - still) > 1)
end

function tests.every_filled_shape_is_clockwise()
    for rank = 0, 6 do
        for _, effect in ipairs({ "none", "rankUp", "hit", "hurt" }) do
            local meter = Meter.new()
            if effect ~= "none" then meter[effect](meter) end
            meter.level = 50
            for _, shape in ipairs(draw(meter, rank).shapes) do
                local p = shape.points
                for i = 1, #p >= 3 and #p or 0 do
                    assert(turn(p[i], p[i % #p + 1], p[(i + 1) % #p + 1]) > -1e-6,
                        ("rank %d, %s: a %s turns the wrong way"):format(rank, effect, shape.kind))
                end
            end
        end
    end
end

function tests.one_white_title()
    for rank = 0, 6 do
        for _, effect in ipairs({ "none", "hit", "rankUp" }) do
            local meter = Meter.new()
            if effect ~= "none" then meter[effect](meter) end
            local record = draw(meter, rank)
            assert(count(record, WHITE, "text") == 1, ("rank %d, %s"):format(rank, effect))
            assert(record.shapes[#record.shapes].text == TITLES[rank + 1])
        end
    end
end

function tests.a_white_line_marks_the_level()
    local _, y, scale = Meter.layout(3, 3440, 1440)
    local want, seen = y + 140 * scale / 2, 0
    local meter = Meter.new()
    meter.level = 50
    for _, shape in ipairs(draw(meter, 3).shapes) do
        if shape.colour == WHITE and shape.kind ~= "text" then
            assert(math.abs(shape.clip[2] - want) < 0.01, "the line is not at the level")
            assert(math.abs(shape.clip[4] - shape.clip[2] - 5.4) < 0.01, "the line has the wrong thickness")
            seen = seen + 1
        end
    end
    assert(seen > 0, "no line")
end

function tests.every_edge_has_a_thin_line()
    for rank, letters in pairs({ [0] = "D", "C", "B", "A", "S", "SS", "SSS" }) do
        local edges = 0
        for ch in letters:gmatch(".") do
            for _, loop in ipairs(Meter.glyphs[ch].loops) do edges = edges + #loop end
        end
        local lines = count(draw(Meter.new(), rank), stub.colour(COLOURS[rank + 1]), "line")
        assert(lines == edges, ("%s has %d lines for %d edges"):format(letters, lines, edges))
    end
end

function tests.letters_stand_side_by_side()
    local function width(rank)
        local left, _, right = bounds(draw(Meter.new(), rank).shapes, BODY)
        return right - left
    end
    assert(width(5) > 1.4 * width(4), "the letters of SS overlap")
    assert(width(6) > 1.9 * width(4), "the letters of SSS overlap")
end

function tests.a_slam_starts_big()
    local function height(meter)
        local _, top, _, bottom = bounds(draw(meter, 4).shapes, DARK)
        return bottom - top
    end
    local meter = Meter.new()
    local rest = height(meter)
    meter:rankUp()
    assert(height(meter) > 1.5 * rest)
end

-- The body turns lighter, so its own colour is gone while the flash lasts.
function tests.slams_and_hits_flash()
    for _, case in ipairs({
        { "slam", 1, true }, { "slam", 0.5, false }, { "hitFx", 1, true }, { "hitFx", 0.5, false },
    }) do
        local effect, strength, flashes = unpack(case)
        local meter = Meter.new()
        meter[effect] = strength
        assert((count(draw(meter, 4), BODY) == 0) == flashes, ("%s at %.1f"):format(effect, strength))
    end
end

function tests.only_a_slam_has_streaks()
    local function streaks(meter)
        local n = 0
        for _, shape in ipairs(draw(meter, 4).shapes) do
            if shape.kind == "quad" and stub.alpha(shape.colour) < 255 then n = n + 1 end
        end
        return n
    end
    local meter = Meter.new()
    meter:hit()
    assert(streaks(meter) == 0, "a hit has streaks")
    meter:rankUp()
    assert(streaks(meter) == 7, streaks(meter) .. " streaks in a slam")
end

-- The left side of the D runs its full height, so every slice draws it.
function tests.torn_slices_slide_apart()
    local meter = Meter.new()
    meter.hitFx = 0.5
    local places, different, slices = {}, 0, 0
    for _, shape in ipairs(draw(meter, 0).shapes) do
        local left, top, _, bottom = bounds({ shape }, BODY)
        if bottom - top > 200 then
            local at = ("%.1f"):format(left)
            slices = slices + 1
            if not places[at] then different = different + 1 end
            places[at] = true
        end
    end
    assert(slices == 9, slices .. " slices")
    assert(different >= 7, ("only %d places for 9 slices"):format(different))
end

-- An open window or clip would spoil what the game and other mods draw after it.
function tests.a_drawing_error_leaves_imgui_balanced()
    for _, name in ipairs({ "ImDrawListAddLine", "ImDrawListAddText", "ImDrawListAddQuadFilled" }) do
        local said, realPrint, record = {}, print
        ImGui, record = stub.new()
        ImGui[name] = function() error("no such call") end
        ImGuiWindowFlags, ImGuiCond = stub.windowFlags, stub.cond
        GetDisplayResolution = function() return 3440, 1440 end
        print = function(text) table.insert(said, text) end
        local meter = Meter.new()
        meter:hit()
        local ok, reason = pcall(function()
            meter:draw(4, "Super")
            meter:draw(4, "Super")
        end)
        print = realPrint
        assert(ok, name .. " raised: " .. tostring(reason))
        assert(record.windows == 2 and record.openWindows == 0 and #record.clips == 0, name)
        assert(#said == 1 and said[1]:find("no such call", 1, true), name .. ": said " .. #said .. " times")
    end
end

return tests
