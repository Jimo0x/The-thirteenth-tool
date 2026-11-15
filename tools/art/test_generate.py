import subprocess
import sys
from pathlib import Path

import pytest
from PIL import Image

ART_DIR = Path(__file__).parent
sys.path.insert(0, str(ART_DIR))

import generate  # noqa: E402

EXPECTED_SIZES = {
    "player.png": (32 * 8, 32 * 14),
    "lantern_bearer.png": (32 * 6, 32 * 3),
    "tiles.png": (48, 16),
    "props.png": (16 * 9, 16),
    "slash.png": (26 * 3, 22),
    "bg_reliquary_far.png": (480, 270),
    "bg_reliquary_mid.png": (480, 270),
    "bg_reliquary_near.png": (480, 270),
}


def run_generate(out: Path) -> None:
    subprocess.run([sys.executable, str(ART_DIR / "generate.py"), "--out", str(out)], check=True)


@pytest.fixture(scope="module")
def sheets(tmp_path_factory) -> Path:
    out = tmp_path_factory.mktemp("sprites")
    run_generate(out)
    return out


@pytest.mark.parametrize("name,size", EXPECTED_SIZES.items())
def test_sheet_has_exact_size(sheets, name, size):
    assert Image.open(sheets / name).size == size


@pytest.mark.parametrize("name", ["player.png", "lantern_bearer.png", "slash.png"])
def test_silhouettes_use_only_the_declared_palette(sheets, name):
    allowed = {tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in generate.PALETTES["reliquary"].values()}
    image = Image.open(sheets / name).convert("RGBA")
    stray = {(r, g, b, a) for _, (r, g, b, a) in image.getcolors(1 << 16)
             if a != 0 and (a != 255 or (r, g, b) not in allowed)}
    assert not stray, f"{name} uses colours outside the palette: {sorted(stray)[:8]}"


def test_silhouettes_are_not_empty(sheets):
    image = Image.open(sheets / "player.png").convert("RGBA")
    assert image.getbbox() is not None


PLAYER_ANIMS = [("idle", 6), ("run", 8), ("jump", 3), ("fall", 3), ("land", 3), ("attack_side", 5),
                ("attack_up", 5), ("attack_down", 5), ("dash", 4), ("hurt", 3), ("heal", 6), ("steal", 4),
                ("shadow_power", 4), ("death", 8)]


def player_cells(sheets):
    image = Image.open(sheets / "player.png").convert("RGBA")
    for row, (anim, count) in enumerate(PLAYER_ANIMS):
        for col in range(8):
            yield anim, col, col < count, image.crop((col * 32, row * 32, col * 32 + 32, row * 32 + 32))


def test_player_rows_follow_the_contract():
    assert generate.PLAYER_ANIMS == PLAYER_ANIMS


def test_every_declared_player_frame_is_drawn_and_unused_cells_are_empty(sheets):
    for anim, col, declared, cell in player_cells(sheets):
        assert (cell.getbbox() is not None) == declared, f"{anim} frame {col}"


@pytest.mark.parametrize("anim", ["idle", "run", "land"])
def test_feet_touch_the_bottom_row(sheets, anim):
    for name, col, declared, cell in player_cells(sheets):
        if name == anim and declared:
            bottom = [cell.getpixel((x, 31))[3] for x in range(32)]
            assert any(bottom), f"{anim} frame {col} floats above the ground"


def test_player_has_no_semi_transparent_pixels(sheets):
    image = Image.open(sheets / "player.png").convert("RGBA")
    assert {a for _, (_, _, _, a) in image.getcolors(1 << 16)} <= {0, 255}


def test_generation_is_deterministic(sheets, tmp_path):
    run_generate(tmp_path)
    for name in EXPECTED_SIZES:
        assert (tmp_path / name).read_bytes() == (sheets / name).read_bytes(), name
