"""Draws the meter outside the game, from the calls meter.lua really makes.

    uv run --no-project --with lupa==2.9 --with pillow python tools/draw_meter.py out.png [screenshot.png] [options]

With a screenshot of the game as the background it shows where the meter would sit among
the game's own interface. Every panel is the right-hand part of the screen. This shows
shapes, colours and placement. It cannot show sharpness, the real font or frame rate.
"""

import argparse
from pathlib import Path

from lupa.luajit21 import LuaRuntime
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent

SHOOT = """
local Meter, stub = require("meter"), require("tests/imgui_stub")
local titles = { "Dull", "Competent", "Badass", "Amazing", "Super", "Shmoovin'", "SMOKIN' SEXY STYLE" }
return function(rank, width, height, level, slam, hit, quest)
    local meter, record = Meter.new(), nil
    meter.level, meter.slam, meter.hitFx, meter.time = level, slam, hit, 1
    ImGui, record = stub.new()
    ImGuiWindowFlags, ImGuiCond = stub.windowFlags, stub.cond
    GetDisplayResolution = function() return width, height end
    meter:draw(rank, titles[rank + 1], quest)
    return record.shapes
end
"""


def paint(image, shapes, font_path):
    for shape in shapes.values():
        packed = int(shape.colour)
        colour = tuple(packed >> shift & 255 for shift in (0, 8, 16, 24))
        points = [tuple(point.values()) for point in shape.points.values()]
        layer = Image.new("RGBA", image.size)
        draw = ImageDraw.Draw(layer)
        if shape.kind == "text":
            # The stub guesses the text's width, so anchor on the right, where it lines up.
            size = round(shape.size / 1.362)
            font = (
                ImageFont.truetype(font_path, size)
                if font_path
                else ImageFont.load_default(size)
            )
            draw.text(
                (points[0][0] + shape.width, points[0][1]),
                shape.text,
                colour,
                font,
                anchor="ra",
            )
        elif shape.kind == "line":
            draw.line(points, colour, max(1, round(shape.thickness)))
        else:
            draw.polygon(points, colour)
        left, top, right, bottom = (round(edge) for edge in shape.clip.values())
        if right > left and bottom > top:
            part = layer.crop((left, top, right, bottom))
            image.paste(part, (left, top), part)


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("output", type=Path)
    parser.add_argument("screenshot", type=Path, nargs="?")
    parser.add_argument("--ranks", default="0,1,2,3,4,5,6", help="0 is D and 6 is SSS")
    parser.add_argument(
        "--size", default="1720x720", help="screen size when there is no screenshot"
    )
    parser.add_argument(
        "--level", type=float, default=65, help="how full the letter is, 0 to 100"
    )
    parser.add_argument(
        "--slam", type=float, default=0, help="1 is the start of a rank up"
    )
    parser.add_argument("--hit", type=float, default=0, help="1 is the moment of a hit")
    parser.add_argument(
        "--quest",
        type=float,
        help="where the quest text ends, as a share of screen height",
    )
    parser.add_argument(
        "--font", help="CET's fonts/NotoSans-Regular.ttf, for the real title"
    )
    args = parser.parse_args()

    if args.screenshot:
        background = Image.open(args.screenshot).convert("RGB")
    else:
        background = Image.new(
            "RGB", tuple(int(side) for side in args.size.split("x")), "#3c4658"
        )

    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.globals().package.path = f"{ROOT.as_posix()}/?.lua"
    shoot = lua.execute(SHOOT)

    width, height = background.size
    panels = []
    for rank in (int(rank) for rank in args.ranks.split(",")):
        image = background.copy()
        paint(
            image,
            shoot(rank, width, height, args.level, args.slam, args.hit, args.quest),
            args.font,
        )
        panels.append(image.crop((width - round(height * 0.75), 0, width, height)))

    across = panels[0].width + 10
    sheet = Image.new("RGB", (across * len(panels) - 10, height), "white")
    for i, panel in enumerate(panels):
        sheet.paste(panel, (i * across, 0))
    sheet.save(args.output)
    print(f"{args.output}: {len(panels)} panels, {sheet.width}x{sheet.height}")


if __name__ == "__main__":
    main()
