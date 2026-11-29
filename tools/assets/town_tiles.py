"""Builds godot/assets/gothicvania/town/tiles.png, the 16 px atlas the town rooms are tiled with,
from the sliced pieces of the Gothicvania Town pack (copied into town/pieces/ by fetch.sh).

Layout (columns x rows of 16 px cells), read by Room.TOWN_TILES:
  row 0: empty (nothing is drawn above a top)
  row 1: street top A, street top B, balcony plank A, balcony plank B
  row 2: earth fill A, earth fill B, -, empty, brick A, brick B
  row 1, columns 4-5: brick with its left edge, brick with its right edge
The bricks are our own (drawn here): the town's walls and ledges, light enough to read as stone
against the night behind them, where the pack's dark earth read as empty boxes.
A street piece is 16x48 with its cobbles from y = 9; the top cell starts on the cobbles so feet
stand on them, and the fill is its dark bottom cell.
"""
import sys
from pathlib import Path
from PIL import Image

town = Path(sys.argv[1])
pieces = town / "pieces"
atlas = Image.new("RGBA", (96, 48))
for column, name in enumerate(["ground", "ground_b"]):
    piece = Image.open(pieces / f"{name}.png").convert("RGBA")
    atlas.paste(piece.crop((0, 9, 16, 25)), (column * 16, 16))
    atlas.paste(piece.crop((0, 32, 16, 48)), (column * 16, 32))
plank = Image.open(pieces / "top_wood.png").convert("RGBA")
atlas.paste(plank, (32, 16))
atlas.paste(plank.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (48, 16))
MORTAR = (38, 27, 36, 255)
BRICKS = [(98, 62, 60, 255), (86, 55, 56, 255), (110, 70, 63, 255), (78, 50, 54, 255)]
LIGHT = (132, 88, 74, 255)
SHADE = (58, 38, 44, 255)


def bricks(x0, edge=0):
    """Four courses of 8x4 bricks, every other course offset by half a brick; 32 px period over
    the A/B pair. `edge` -1/1 darkens the left/right column, where the wall turns away."""
    for y in range(16):
        course, row = divmod(y, 4)
        for x in range(16):
            gx = x0 + x
            shift = 4 if course % 2 else 0
            bx, col = divmod(gx + shift, 8)
            if row == 3 or col == 7:
                colour = MORTAR
            else:
                colour = BRICKS[(bx * 3 + course * 5) % len(BRICKS)]
                if row == 0 and col < 6:
                    colour = LIGHT if (bx + course) % 3 == 0 else colour
                if row == 2 and col > 0:
                    colour = tuple(max(0, c - 10) for c in colour[:3]) + (255,)
            if (edge == -1 and x == 0) or (edge == 1 and x == 15):
                colour = SHADE
            atlas.putpixel((gx % 16 + (64 if x0 % 32 == 0 else 80), y + (32 if edge == 0 else 16)), colour)


bricks(0)
bricks(16)
bricks(0, -1)
bricks(16, 1)
atlas.save(town / "tiles.png")
print("gothicvania/town/tiles.png")
