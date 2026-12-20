local Meter = require("meter")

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

return tests
