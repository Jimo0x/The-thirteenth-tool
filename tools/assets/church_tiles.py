"""Builds godot/assets/gothicvania/church/tiles.png and columns.png from the Church pack's
tileset.png and column.png (copied there by fetch.sh).

tiles.png, 16 px cells, read by Room.CHURCH_TILES:
  row 0: empty (nothing is drawn above a top)
  row 1: flagstone top A, top B, balustrade rail A, rail B
  row 2: flagstone underside A, B (the cell below a top)
  rows 3-4: two 2x2 slabs of cracked stone for the depths
The pack's flagstones start 7 px down their cell, so the tops are cut from there: feet then stand
on the stone, not 7 px above or inside it.
columns.png: the carved column alone in a 320 px wide strip, so a repeating layer spaces them out.
"""
import sys
from pathlib import Path
from PIL import Image

church = Path(sys.argv[1])
sheet = Image.open(church / "tileset.png").convert("RGBA")
SURFACE = 167  # first row of the flagstones' light top (cells 4-6, 10)
atlas = Image.new("RGBA", (64, 80))
for column, x in enumerate([64, 80]):
    atlas.paste(sheet.crop((x, SURFACE, x + 16, SURFACE + 16)), (column * 16, 16))
    atlas.paste(sheet.crop((x, SURFACE + 16, x + 16, SURFACE + 32)), (column * 16, 32))
atlas.paste(sheet.crop((224, 118, 240, 134)), (32, 16))
atlas.paste(sheet.crop((224, 118, 240, 134)).transpose(Image.Transpose.FLIP_LEFT_RIGHT), (48, 16))
atlas.paste(sheet.crop((16, 112, 48, 144)), (0, 48))
atlas.paste(sheet.crop((64, 112, 96, 144)), (32, 48))
atlas.save(church / "tiles.png")

column = Image.open(church / "column.png").convert("RGBA")
strip = Image.new("RGBA", (320, column.height))
strip.paste(column, ((320 - column.width) // 2, 0))
strip.save(church / "columns.png")
print("gothicvania/church/tiles.png, columns.png")
