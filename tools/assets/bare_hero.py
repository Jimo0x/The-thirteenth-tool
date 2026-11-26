"""Writes hero strips without the sword's slash arc, for the weapons that draw their own effects.

The arc and the thin blade are drawn in a few light colours that the hair and skin use too. The
blade's patches are long (wider or taller than MAX_EXTENT); the hair is a compact tuft. So any
connected patch of those colours that long is erased. Usage: python3 -I tools/assets/bare_hero.py godot/assets/gothicvania/hero
"""
import sys
from pathlib import Path

from PIL import Image

BLADE = {(0xFF, 0xD9, 0xB9), (0xAF, 0x97, 0x85), (0xFF, 0xDB, 0xB9), (0xC6, 0x99, 0x85)}
MAX_EXTENT = 12
STRIPS = ["attack", "jump-attack", "crouch-slash"]


def strip_blade(image: Image.Image) -> Image.Image:
    image = image.convert("RGBA")
    pixels = image.load()
    width, height = image.size
    seen = set()
    for start_y in range(height):
        for start_x in range(width):
            if (start_x, start_y) in seen or pixels[start_x, start_y][3] == 0:
                continue
            if pixels[start_x, start_y][:3] not in BLADE:
                continue
            patch, stack = [], [(start_x, start_y)]
            seen.add((start_x, start_y))
            while stack:
                x, y = stack.pop()
                patch.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < width and 0 <= ny < height and (nx, ny) not in seen:
                        p = pixels[nx, ny]
                        if p[3] and p[:3] in BLADE:
                            seen.add((nx, ny))
                            stack.append((nx, ny))
            xs = [x for x, _ in patch]
            ys = [y for _, y in patch]
            if max(xs) - min(xs) >= MAX_EXTENT or max(ys) - min(ys) >= MAX_EXTENT:
                for x, y in patch:
                    pixels[x, y] = (0, 0, 0, 0)
    return image


def main(hero_dir: Path) -> None:
    for name in STRIPS:
        source = hero_dir / f"{name}.png"
        if not source.exists():
            sys.exit(f"bare_hero: {source} is missing; run tools/assets/fetch.sh first")
        strip_blade(Image.open(source)).save(hero_dir / f"{name}-bare.png")
        print(f"{name}-bare.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
