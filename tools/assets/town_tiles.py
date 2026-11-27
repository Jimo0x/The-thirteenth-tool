"""Builds godot/assets/gothicvania/town/tiles.png, the 16 px atlas the town rooms are tiled with,
from the sliced pieces of the Gothicvania Town pack (copied into town/pieces/ by fetch.sh).

Layout (columns x rows of 16 px cells), read by Room.TOWN_TILES:
  row 0: empty (nothing is drawn above a top)
  row 1: street top A, street top B, balcony plank A, balcony plank B
  row 2: earth fill A, earth fill B, -, empty
A street piece is 16x48 with its cobbles from y = 9; the top cell starts on the cobbles so feet
stand on them, and the fill is its dark bottom cell.
"""
import sys
from pathlib import Path
from PIL import Image

town = Path(sys.argv[1])
pieces = town / "pieces"
atlas = Image.new("RGBA", (64, 48))
for column, name in enumerate(["ground", "ground_b"]):
    piece = Image.open(pieces / f"{name}.png").convert("RGBA")
    atlas.paste(piece.crop((0, 9, 16, 25)), (column * 16, 16))
    atlas.paste(piece.crop((0, 32, 16, 48)), (column * 16, 32))
plank = Image.open(pieces / "top_wood.png").convert("RGBA")
atlas.paste(plank, (32, 16))
atlas.paste(plank.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (48, 16))
atlas.save(town / "tiles.png")
print("gothicvania/town/tiles.png")
