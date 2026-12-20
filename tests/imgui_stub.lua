-- Stands in for the part of CET's ImGui that the meter draws with, and records it.
-- Names and flag values are copied from CET 1.39.2 (sol_imgui.h, Dear ImGui 1.91.1).
-- Anything else raises, so a typo fails here instead of in the game.

local stub = {}

local function strict(what, names)
    return setmetatable(names, {
        __index = function(_, name)
            error(("%s.%s is not in the list copied from CET"):format(what, tostring(name)), 2)
        end,
    })
end

stub.windowFlags = strict("ImGuiWindowFlags", {
    NoTitleBar = 0x1,
    NoResize = 0x2,
    NoMove = 0x4,
    NoScrollbar = 0x8,
    NoCollapse = 0x20,
    NoDecoration = 0x2b,
    NoBackground = 0x80,
    NoSavedSettings = 0x100,
    NoMouseInputs = 0x200,
    NoFocusOnAppearing = 0x1000,
    NoBringToFrontOnFocus = 0x2000,
    NoNav = 0x30000,
    NoInputs = 0x30200,
})

stub.cond = strict("ImGuiCond", { Always = 1, Once = 2, FirstUseEver = 4, Appearing = 8 })

local function pack(r, g, b, a)
    local function byte(v) return math.floor(v * 255 + 0.5) end
    return byte(r) + byte(g) * 2 ^ 8 + byte(b) * 2 ^ 16 + byte(a) * 2 ^ 24
end

-- The packed colour for "#rrggbb", opaque.
function stub.colour(hex)
    local function channel(i) return tonumber(hex:sub(i, i + 1), 16) / 255 end
    return pack(channel(2), channel(4), channel(6), 1)
end

function stub.alpha(colour)
    return math.floor(colour / 2 ^ 24)
end

-- Returns the ImGui table and what it recorded: `shapes`, each with kind, colour,
-- points and the clip in force, plus `flags` and the two nesting depths.
function stub.new()
    local drawList = {}
    local record = { shapes = {}, windows = 0, openWindows = 0, clips = {} }

    local function add(kind, list, colour, coords, extra)
        assert(list == drawList, "drew on something that is not the draw list")
        assert(record.openWindows == 1, "drew outside the window")
        assert(type(colour) == "number", "colour is not a number")
        local points = {}
        for i, v in ipairs(coords) do
            assert(type(v) == "number" and v == v, kind .. " got a coordinate that is not a number")
            if i % 2 == 0 then points[i / 2] = { coords[i - 1], v } end
        end
        local shape = extra or {}
        shape.kind, shape.colour, shape.points = kind, colour, points
        shape.clip = record.clips[#record.clips]
        record.shapes[#record.shapes + 1] = shape
    end

    local ImGui = strict("ImGui", {
        SetNextWindowPos = function(x, y, cond) assert(x and y and cond) end,
        SetNextWindowSize = function(w, h, cond) assert(w > 0 and h > 0 and cond) end,
        Begin = function(name, flags)
            assert(type(name) == "string" and type(flags) == "number")
            record.flags = flags
            record.windows = record.windows + 1
            record.openWindows = record.openWindows + 1
            return true
        end,
        End = function()
            assert(#record.clips == 0, "a clip was left pushed")
            record.openWindows = record.openWindows - 1
            assert(record.openWindows == 0, "End without Begin")
        end,
        GetWindowDrawList = function() return drawList end,
        PushClipRect = function(x1, y1, x2, y2, intersect)
            assert(type(intersect) == "boolean")
            local now = record.clips[#record.clips]
            if intersect and now then
                x1, y1 = math.max(x1, now[1]), math.max(y1, now[2])
                x2, y2 = math.min(x2, now[3]), math.min(y2, now[4])
            end
            record.clips[#record.clips + 1] = { x1, y1, x2, y2 }
        end,
        PopClipRect = function()
            assert(#record.clips > 0, "PopClipRect without a push")
            record.clips[#record.clips] = nil
        end,
        GetColorU32 = function(r, g, b, a) return pack(r, g, b, a) end,
        GetFontSize = function() return 18 end,
        CalcTextSize = function(text) return #text * 7.2, 18 end,
        ImDrawListAddQuadFilled = function(list, x1, y1, x2, y2, x3, y3, x4, y4, colour)
            add("quad", list, colour, { x1, y1, x2, y2, x3, y3, x4, y4 })
        end,
        ImDrawListAddTriangleFilled = function(list, x1, y1, x2, y2, x3, y3, colour)
            add("triangle", list, colour, { x1, y1, x2, y2, x3, y3 })
        end,
        ImDrawListAddLine = function(list, x1, y1, x2, y2, colour, thickness)
            assert(thickness > 0)
            add("line", list, colour, { x1, y1, x2, y2 }, { thickness = thickness })
        end,
        ImDrawListAddText = function(list, size, x, y, colour, text)
            add("text", list, colour, { x, y }, { size = size, text = text, width = #text * 7.2 * size / 18 })
        end,
    })

    return ImGui, record
end

return stub
