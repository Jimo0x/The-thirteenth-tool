#!/usr/bin/env python3
"""Gives each champion (mini-boss) a body of its own: downloads the CC-BY sheets from OpenGameArt
(Balmer & Redshrike, see CREDITS.md) and cuts their grids into one strip per animation, named
after the animations of the Redite the champion is built on (Champion.ALL[*].base).

    python3 -I tools/assets/champions.py   # writes godot/assets/champions/<look>/<anim>.png
"""
import hashlib
import io
import os
import subprocess
import sys
import zipfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "umbral-hollow" / "assets"
OUT = ROOT / "godot" / "assets" / "champions"
# OpenGameArt answers 403 to curl's own user agent.
AGENT = "Mozilla/5.0 (X11; Linux x86_64) Gecko/20100101 Firefox/128.0"

# cache name, sha256, url
SOURCES = {
    "ars_notoria.zip": ("a6cb0336cbfe075b33494dcef9f82117846034f9b367e8f9b084ed38e571d971", "https://opengameart.org/sites/default/files/spritesheets.zip"),
    "wartaur.png": ("d821fe5169aeaa432d8ecc458d6d44bf115d90c4ae6c135a43421f4f58edcd76", "https://opengameart.org/sites/default/files/redshrike-wartaur-alpha.png"),
    "golem.png": ("cf04fc4bcbbf4306768a8439de7e382de9111b326af0a22e852bb0af0eda466d", "https://opengameart.org/sites/default/files/redshrike-thompson-golem-pal2-alpha.png"),
    "blatty.png": ("d67a3e4b9fc2464d48c90c3b7f3bd124066d82c0ab0c20bb6839313a4e7019ef", "https://opengameart.org/sites/default/files/redshrike-blatty-alpha.png"),
}


def row(r, cols):
    return [(r, c) for c in cols]


# look: (source, member in zip or None, cell size, {anim: cells in play order as (row, col)})
LOOKS = {
    "shadow": ("ars_notoria.zip", "spritesheets/shadow-80x70.png", (80, 70), {
        "buried": row(0, [0]),
        "rise": row(0, range(4)) + row(1, range(4)) + row(2, range(4)),
        "walk": row(4, range(4)),
    }),
    "andromalius": ("ars_notoria.zip", "spritesheets/andromalius-57x88.png", (57, 88), {
        "walk": row(0, range(8)),
    }),
    "thorn_mage": ("ars_notoria.zip", "spritesheets/mage-3-87x110.png", (87, 110), {
        "walk": row(0, range(4)),
    }),
    "wartaur": ("wartaur.png", None, (80, 80), {
        "run": row(0, range(4)),
        "rest": row(0, [0]),
        "crouch": row(1, [0]),
        "leap": row(1, [1, 2, 3]),
    }),
    "minion": ("ars_notoria.zip", "spritesheets/minion-45x66.png", (45, 66), {
        "fly": row(0, range(3)) + row(1, range(3)),
    }),
    "staff_mage": ("ars_notoria.zip", "spritesheets/mage-2-122x110.png", (122, 110), {
        "idle": row(0, range(4)),
        "cast": row(1, range(4)),
    }),
    "gnu": ("ars_notoria.zip", "spritesheets/gnu-120x100.png", (120, 100), {
        "idle": row(0, range(5)),
        "walk": row(1, range(5)),
        "run": row(1, range(5)),
        "windup": row(2, range(5)),
    }),
    "robe_mage": ("ars_notoria.zip", "spritesheets/mage-1-85x94.png", (85, 94), {
        "idle": row(0, range(4)),
        "appear": row(1, [3, 2, 1, 0]),
        "vanish": row(1, range(4)),
        "shriek": row(1, range(4)),
    }),
    "disciple": ("ars_notoria.zip", "spritesheets/disciple-45x51.png", (45, 51), {
        "buried": row(2, [2]),
        "rise": row(2, [2, 1, 0]) + row(0, [0]),
        "walk": row(0, range(4)),
    }),
    "golem": ("golem.png", None, (64, 72), {
        "buried": row(2, [5]),
        "rise": row(2, [5, 4, 3]) + row(1, [0]),
        "walk": row(1, range(6)),
    }),
    "blatty": ("blatty.png", None, (64, 64), {
        "idle": row(0, range(4)),
        "appear": row(1, range(4)),
        "vanish": row(1, [3, 2, 1, 0]),
        "shriek": row(1, range(4)),
    }),
}


def fetch(name):
    sha, url = SOURCES[name]
    path = CACHE / name
    if not path.exists() or hashlib.sha256(path.read_bytes()).hexdigest() != sha:
        CACHE.mkdir(parents=True, exist_ok=True)
        subprocess.run(["curl", "-fL", "--retry", "3", "-A", AGENT, url, "-o", str(path)], check=True)
        if hashlib.sha256(path.read_bytes()).hexdigest() != sha:
            sys.exit(f"champions: {name} does not match its pinned sha256; the upstream file changed, check it then update the hash")
    return path


def sheet(source, member):
    path = fetch(source)
    data = zipfile.ZipFile(path).read(member) if member else path.read_bytes()
    image = Image.open(io.BytesIO(data)).convert("RGBA")
    # Redshrike's sheets fill unused cells with pure blue.
    image.putdata([(0, 0, 0, 0) if p[:3] == (0, 0, 255) else p for p in image.getdata()])
    return image


def main():
    for look, (source, member, (w, h), anims) in LOOKS.items():
        image = sheet(source, member)
        (OUT / look).mkdir(parents=True, exist_ok=True)
        for anim, cells in anims.items():
            strip = Image.new("RGBA", (w * len(cells), h))
            for i, (r, c) in enumerate(cells):
                strip.paste(image.crop((c * w, r * h, c * w + w, r * h + h)), (i * w, 0))
            strip.save(OUT / look / f"{anim}.png")


main()
