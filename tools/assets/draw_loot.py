#!/usr/bin/env python3
"""Draws where things are found (our own pixel art): a reliquary chest, shut and open, that holds
a room's treasure, and a clay jar that breaks into a few shards of bronze. Both stand on their
bottom row.

    python3 tools/assets/draw_loot.py   # writes godot/assets/loot/*.png
"""
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "loot")

OUTLINE = (20, 12, 10, 255)
WOOD = (92, 56, 34, 255)
WOOD_LIGHT = (124, 80, 48, 255)
WOOD_DARK = (60, 36, 22, 255)
IRON = (70, 70, 80, 255)
IRON_LIGHT = (120, 120, 132, 255)
BRONZE = (196, 140, 60, 255)
BRONZE_LIGHT = (240, 196, 110, 255)
INSIDE = (30, 16, 12, 255)
GLOW = (255, 220, 150, 255)
CLAY = (132, 72, 50, 255)
CLAY_LIGHT = (168, 98, 66, 255)
CLAY_DARK = (90, 48, 36, 255)

WIDTH, HEIGHT = 28, 26
BODY_TOP = 12


def body(draw):
    """The box: planks, iron bands at the corners, a bronze lock plate."""
    draw.rectangle((1, BODY_TOP, WIDTH - 2, HEIGHT - 1), fill=WOOD, outline=OUTLINE)
    for y in range(BODY_TOP + 4, HEIGHT - 1, 4):
        draw.line((2, y, WIDTH - 3, y), fill=WOOD_DARK)
    draw.line((2, BODY_TOP + 1, WIDTH - 3, BODY_TOP + 1), fill=WOOD_LIGHT)
    for x in (2, WIDTH - 5):
        draw.rectangle((x, BODY_TOP + 1, x + 2, HEIGHT - 2), fill=IRON)
        draw.line((x, BODY_TOP + 1, x, HEIGHT - 2), fill=IRON_LIGHT)
    draw.rectangle((11, BODY_TOP + 2, 16, BODY_TOP + 8), fill=BRONZE, outline=OUTLINE)
    draw.point((13, BODY_TOP + 5), fill=OUTLINE)
    draw.point((14, BODY_TOP + 5), fill=OUTLINE)
    draw.point((12, BODY_TOP + 3), fill=BRONZE_LIGHT)


def chest_closed():
    image = Image.new("RGBA", (WIDTH, HEIGHT), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    body(draw)
    # The rounded lid, a little wider than the box.
    draw.rounded_rectangle((0, 4, WIDTH - 1, BODY_TOP + 1), radius=4, fill=WOOD_LIGHT, outline=OUTLINE)
    draw.line((3, 6, WIDTH - 4, 6), fill=(150, 100, 60, 255))
    for x in (2, WIDTH - 5):
        draw.rectangle((x, 5, x + 2, BODY_TOP), fill=IRON)
    draw.rectangle((12, 8, 15, BODY_TOP + 2), fill=BRONZE, outline=OUTLINE)  # the hasp
    image.save(os.path.join(OUT, "chest_closed.png"))


def chest_open():
    image = Image.new("RGBA", (WIDTH, HEIGHT), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    # The lid thrown back: its inside, seen edge-on above the box.
    draw.rectangle((1, 0, WIDTH - 2, 5), fill=WOOD_DARK, outline=OUTLINE)
    for x in (2, WIDTH - 5):
        draw.rectangle((x, 1, x + 2, 4), fill=IRON)
    draw.rectangle((2, 6, WIDTH - 3, BODY_TOP), fill=INSIDE, outline=OUTLINE)
    draw.line((5, BODY_TOP - 1, WIDTH - 6, BODY_TOP - 1), fill=GLOW)  # light still in the bottom
    body(draw)
    image.save(os.path.join(OUT, "chest_open.png"))


def jar():
    image = Image.new("RGBA", (14, 18), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.ellipse((0, 4, 13, 17), fill=CLAY, outline=OUTLINE)
    draw.rectangle((4, 1, 9, 5), fill=CLAY_DARK, outline=OUTLINE)  # the neck
    draw.line((3, 0, 10, 0), fill=OUTLINE)
    draw.arc((2, 6, 11, 15), 200, 260, fill=CLAY_LIGHT, width=2)  # where the light catches it
    draw.line((2, 11, 11, 11), fill=CLAY_DARK)  # a painted band
    draw.point((5, 11), fill=BRONZE)
    draw.point((8, 11), fill=BRONZE)
    image.save(os.path.join(OUT, "jar.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    chest_closed()
    chest_open()
    jar()


if __name__ == "__main__":
    main()
