#!/usr/bin/env python3
"""Draws the inside of the town's houses (our own pixel art, no third-party source): the back wall
(plaster between dark timbers over a panelled wainscot, a shuttered window) and the furniture —
table, bed, shelves, hearth, cupboard. Furniture stands on its bottom row.

    python3 tools/assets/draw_interior.py   # writes godot/assets/interior/*.png
"""
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "interior")

OUTLINE = (20, 12, 10, 255)
TIMBER = (58, 36, 24, 255)
TIMBER_LIGHT = (84, 54, 34, 255)
PLASTER = (92, 74, 62, 255)
PLASTER_LIGHT = (104, 85, 70, 255)
PLASTER_DARK = (80, 63, 54, 255)
PANEL = (66, 42, 30, 255)
PANEL_LIGHT = (88, 58, 40, 255)
WOOD = (110, 70, 42, 255)
WOOD_LIGHT = (140, 94, 56, 255)
WOOD_DARK = (74, 46, 28, 255)
CLOTH = (120, 36, 40, 255)
CLOTH_LIGHT = (150, 56, 54, 255)
LINEN = (196, 184, 160, 255)
STONE = (96, 90, 96, 255)
STONE_DARK = (62, 58, 66, 255)
EMBER = (255, 150, 60, 255)
FLAME = (255, 220, 120, 255)
NIGHT = (24, 30, 52, 255)
BOOKS = [(120, 40, 40, 255), (50, 70, 110, 255), (70, 96, 60, 255), (140, 110, 60, 255)]


def save(name, image):
    image.save(os.path.join(OUT, name + ".png"))


def wall():
    """96x112, repeats both ways: timber posts at the edges, a rail, plaster, a wainscot."""
    image = Image.new("RGBA", (96, 112), PLASTER)
    draw = ImageDraw.Draw(image)
    for y in range(0, 80, 3):  # the plaster's grain
        for x in range((y * 7) % 11, 96, 11):
            draw.point((x, y), fill=PLASTER_LIGHT if (x + y) % 2 else PLASTER_DARK)
    # The shuttered window, night outside.
    draw.rectangle((36, 18, 59, 49), fill=TIMBER)
    draw.rectangle((39, 21, 56, 46), fill=NIGHT)
    draw.line((47, 21, 47, 46), fill=TIMBER, width=2)
    draw.line((39, 33, 56, 33), fill=TIMBER, width=2)
    draw.point((52, 26), fill=(200, 210, 240, 255))
    draw.rectangle((34, 50, 61, 52), fill=TIMBER_LIGHT)
    # Posts, rail and the beam along the top.
    for x in (0, 94):
        draw.rectangle((x, 0, x + 1, 111), fill=TIMBER)
    draw.rectangle((0, 0, 95, 3), fill=TIMBER)
    draw.line((0, 4, 95, 4), fill=TIMBER_LIGHT)
    draw.line((2, 60, 34, 6), fill=TIMBER, width=3)  # a brace
    draw.rectangle((0, 78, 95, 81), fill=TIMBER_LIGHT)
    # Wainscot: panels under the rail.
    draw.rectangle((0, 82, 95, 111), fill=PANEL)
    for x in range(4, 96, 24):
        draw.rectangle((x, 86, x + 18, 107), outline=PANEL_LIGHT)
        draw.line((x + 1, 107, x + 18, 107), fill=OUTLINE)
    save("wall", image)


def table():
    image = Image.new("RGBA", (56, 26), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for x in (2, 46):  # the chairs either side
        draw.rectangle((x, 6, x + 2, 25), fill=WOOD_DARK)
        draw.rectangle((x, 15, x + 7, 17), fill=WOOD)
        draw.rectangle((x + 6, 17, x + 7, 25), fill=WOOD_DARK)
    draw.rectangle((10, 8, 45, 11), fill=WOOD_LIGHT, outline=OUTLINE)
    for x in (13, 41):
        draw.rectangle((x, 12, x + 2, 25), fill=WOOD_DARK)
    draw.rectangle((24, 3, 27, 7), fill=LINEN)  # a candle
    draw.point((25, 1), fill=FLAME)
    draw.point((25, 2), fill=EMBER)
    draw.ellipse((32, 5, 39, 8), fill=STONE)  # a bowl
    save("table", image)


def bed():
    image = Image.new("RGBA", (56, 28), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rectangle((2, 2, 6, 27), fill=WOOD_DARK, outline=OUTLINE)  # headboard
    draw.rectangle((50, 10, 53, 27), fill=WOOD_DARK, outline=OUTLINE)
    draw.rectangle((6, 16, 50, 23), fill=WOOD, outline=OUTLINE)
    draw.rectangle((7, 10, 49, 16), fill=CLOTH)
    draw.line((7, 10, 49, 10), fill=CLOTH_LIGHT)
    draw.rectangle((8, 8, 18, 13), fill=LINEN, outline=OUTLINE)  # pillow
    for x in (8, 47):
        draw.rectangle((x, 24, x + 2, 27), fill=WOOD_DARK)
    save("bed", image)


def shelves():
    image = Image.new("RGBA", (36, 48), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 35, 47), fill=WOOD_DARK, outline=OUTLINE)
    for y in (12, 24, 36):
        draw.rectangle((2, y, 33, y + 1), fill=WOOD_LIGHT)
    for shelf, y in enumerate((3, 15, 27)):
        x = 3
        for i in range(7 - shelf):
            width = 2 + (i + shelf) % 3
            draw.rectangle((x, y + (i % 2), x + width, y + 8), fill=BOOKS[(i + shelf) % len(BOOKS)])
            x += width + 1
            if x > 30:
                break
    draw.ellipse((5, 40, 12, 46), fill=STONE)  # a jug
    draw.rectangle((20, 39, 30, 46), fill=WOOD)  # a box
    save("shelves", image)


def hearth():
    image = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rectangle((4, 0, 43, 47), fill=STONE, outline=OUTLINE)
    for y in range(2, 46, 6):  # stones
        for x in range(6 + (y // 6 % 2) * 5, 42, 10):
            draw.rectangle((x, y, x + 8, y + 4), outline=STONE_DARK)
    draw.rectangle((0, 12, 47, 15), fill=TIMBER_LIGHT, outline=OUTLINE)  # mantel
    draw.rectangle((12, 22, 35, 47), fill=OUTLINE)  # the opening
    draw.polygon([(16, 47), (20, 34), (23, 40), (26, 30), (29, 41), (32, 47)], fill=EMBER)
    draw.polygon([(20, 47), (23, 39), (26, 36), (28, 47)], fill=FLAME)
    draw.rectangle((14, 44, 33, 47), fill=WOOD_DARK)  # logs
    save("hearth", image)


def cupboard():
    image = Image.new("RGBA", (28, 44), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 27, 43), fill=WOOD, outline=OUTLINE)
    draw.rectangle((0, 0, 27, 3), fill=WOOD_DARK)
    for x in (2, 14):
        draw.rectangle((x, 6, x + 11, 39), outline=WOOD_DARK)
        draw.rectangle((x + 2, 8, x + 9, 37), fill=WOOD_LIGHT)
    draw.point((12, 22), fill=(220, 190, 90, 255))
    draw.point((15, 22), fill=(220, 190, 90, 255))
    save("cupboard", image)


def main():
    os.makedirs(OUT, exist_ok=True)
    wall()
    table()
    bed()
    shelves()
    hearth()
    cupboard()


if __name__ == "__main__":
    main()
