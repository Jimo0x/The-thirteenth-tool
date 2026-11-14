import subprocess
import sys
from pathlib import Path

import pytest
from PIL import Image

ART_DIR = Path(__file__).parent
sys.path.insert(0, str(ART_DIR))

import generate  # noqa: E402

EXPECTED_SIZES = {
    "player.png": (24 * 6, 24 * 11),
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


def test_generation_is_deterministic(sheets, tmp_path):
    run_generate(tmp_path)
    for name in EXPECTED_SIZES:
        assert (tmp_path / name).read_bytes() == (sheets / name).read_bytes(), name
