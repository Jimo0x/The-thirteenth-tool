"""Builds godot/assets/gothicvania/swamp/tiles.png from the Swamp pack's tileset.png (copied there
by fetch.sh).

tiles.png, 16 px cells, read by Room.SWAMP_TILES:
  row 0: empty (nothing is drawn above a top)
  row 1: mud top A, mud top B, skull top A, skull top B
  row 2: the cell under each top
  row 3: dark depths A, B, root ledge (planks), -
  row 4: black water A, B (the marsh's hazard: it hurts like spikes)
The pack's ground starts 5 px down its cell, so tops are cut from there and the feet stand on it.
"""
import sys
from pathlib import Path
from PIL import Image

swamp = Path(sys.argv[1])
sheet = Image.open(swamp / "tileset.png").convert("RGBA")
SURFACE = 5


def cell(x: int, y: int) -> Image.Image:
    return sheet.crop((x, y, x + 16, y + 16))


atlas = Image.new("RGBA", (64, 80))
for column, x in enumerate([32, 48, 144, 160]):
    atlas.paste(cell(x, SURFACE), (column * 16, 16))
    atlas.paste(cell(x, SURFACE + 16), (column * 16, 32))
atlas.paste(cell(32, 48), (0, 48))
atlas.paste(cell(144, 48), (16, 48))
atlas.paste(cell(256, 2), (32, 48))
atlas.paste(cell(224, 80), (0, 64))
atlas.paste(cell(240, 80), (16, 64))
atlas.save(swamp / "tiles.png")
print("gothicvania/swamp/tiles.png")
