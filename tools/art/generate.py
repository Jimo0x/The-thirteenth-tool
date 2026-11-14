"""Generates the shadow-puppet sprite sheets and parallax backgrounds.

    python tools/art/generate.py [--out godot/assets/sprites]

Sheet layouts are a contract with the game; see godot/assets/sprites/README.md.
"""

import argparse
import math
import random
from pathlib import Path

from PIL import Image

from silhouette import CORE, EYE, FAR, FLAME, NEAR, SMEAR, Figure, rotate

DEFAULT_OUT = Path(__file__).resolve().parents[2] / "godot" / "assets" / "sprites"

PALETTES = {
    "reliquary": {
        "silhouette": "#08070c",
        "silhouette_far": "#1b1726",
        "rim": "#e8a64a",
        "rim_far": "#8c5a2b",
        "eye": "#bfefff",
        "flame": "#f2b552",
        "flame_core": "#fff1c9",
        "stone_shadow": "#0a0910",
        "stone": "#1a1626",
        "stone_light": "#2b2539",
        "haze_top": "#07061a",
        "haze_high": "#100d2e",
        "haze_mid": "#1a1844",
        "haze_low": "#1a3550",
        "haze_floor": "#24566a",
        "wall_far": "#0c0a24",
        "wall_mid": "#0a0817",
        "glass_dark": "#8a4a22",
        "glass": "#e8a64a",
        "glass_light": "#ffd98e",
        "glass_teal": "#3f8f96",
        "halo_1": "#221a44",
        "halo_2": "#35254a",
        "halo_3": "#55344a",
        "shaft": "#e8a64a",
        "mist": "#5fa3a8",
    },
}

PLAYER_FRAME = 24
PLAYER_ANIMS = [("idle", 4), ("run", 6), ("jump", 2), ("fall", 2), ("attack_side", 3), ("attack_up", 3),
                ("attack_down", 3), ("dash", 3), ("hurt", 2), ("heal", 4), ("death", 6)]


# --- The Shadow -------------------------------------------------------------------------

PLAYER_REST = {
    "hip": (11.5, 19.0), "lean": 0.5, "torso": 5.0, "head": (0.5, -3.5), "hood_tip": (-5.0, -6.0),
    "hem": (5.0, 4.5), "cape_angle": 35.0, "cape_len": 6.0, "cape_width": 2.5, "cape_wave": 0.6, "cape_phase": 0.0,
    "back_foot": (-0.5, 5.0), "front_foot": (0.5, 5.0), "knee": 0.5,
    "hand": None, "blade": None, "smear": None, "eyes": "open", "motes": (), "trail": 0,
}


def player_pose(**changes) -> dict:
    unknown = changes.keys() - PLAYER_REST.keys()
    if unknown:
        raise KeyError(f"unknown pose keys {sorted(unknown)}; allowed: {sorted(PLAYER_REST)}")
    return PLAYER_REST | changes


def draw_player(pose: dict) -> Figure:
    figure = Figure(PLAYER_FRAME, PLAYER_FRAME)
    hx, hy = pose["hip"]
    sx, sy = hx + pose["lean"], hy - pose["torso"]
    cx, cy = sx + pose["head"][0], sy + pose["head"][1]

    for i in range(pose["trail"]):
        figure.limb([(hx - 4 - i * 3, sy + 2 + i * 2), (hx - 8 - i * 3, sy + 2 + i * 2)], 1, FAR)
    _cape(figure, (sx - 1.5, sy + 0.5), pose)
    _leg(figure, (hx - 1.5, hy - 1), pose["back_foot"], pose["knee"], NEAR)
    _leg(figure, (hx + 1.5, hy - 1), pose["front_foot"], pose["knee"], NEAR)

    back_hem, front_hem = pose["hem"]
    figure.polygon([(sx - 2, sy - 1), (sx + 2, sy - 1), (hx + front_hem, hy), (hx + 1, hy - 1),
                    (hx - 1, hy), (hx - back_hem, hy + 0.5)], NEAR)
    figure.ellipse(cx, cy, 3.5, 3, NEAR)
    # The hood rises into a point that trails behind: the Shadow's signature shape.
    tip_x, tip_y = pose["hood_tip"]
    bulge_x, bulge_y = (cx + tip_x * 0.5 + 0.5, cy + tip_y * 0.5 - 2.5)
    figure.polygon([(cx + 2, cy - 2), (cx + 0.5, cy - 3.5), (bulge_x, bulge_y), (cx + tip_x, cy + tip_y),
                    (cx - 2, cy - 2), (cx - 3, cy + 1)], NEAR)

    if pose["hand"] is not None:
        hand = (sx + 1 + pose["hand"][0], sy + 1 + pose["hand"][1])
        figure.limb([(sx + 1, sy + 1), hand], 2, NEAR)
        if pose["blade"] is not None:
            angle, length = pose["blade"]
            bx, by = rotate(length, 0, angle)
            figure.limb([hand, (hand[0] + bx, hand[1] + by)], 1, NEAR)
    if pose["smear"] is not None:
        ox, oy, radius, start, end, thickness = pose["smear"]
        figure.arc(sx + ox, sy + oy, radius, start, end, SMEAR, thickness)
    for mx, my in pose["motes"]:
        figure.pixel(mx, my, EYE)
    _eyes(figure, cx, cy, pose["eyes"])
    return figure


def _cape(figure: Figure, root: tuple, pose: dict) -> None:
    """A ribbon trailing behind the shoulders; angle 0 hangs down, 90 streams straight back."""
    dx, dy = rotate(0, 1, pose["cape_angle"])
    px, py = -dy, dx
    left, right = [], []
    steps = 6
    for i in range(steps + 1):
        t = i / steps
        wave = math.sin(t * math.pi * 1.6 + pose["cape_phase"]) * pose["cape_wave"] * t * 2
        x = root[0] + dx * pose["cape_len"] * t + px * wave
        y = root[1] + dy * pose["cape_len"] * t + py * wave
        half = 1.0 + t * pose["cape_width"]
        left.append((x + px * half, y + py * half))
        right.append((x - px * half, y - py * half))
    (lx, ly), (rx, ry) = left[-1], right[-1]
    # Ragged points at the hem make the cape read as torn cloth, not a paddle.
    tips = [(lx + dx * 2.5, ly + dy * 2.5), ((lx * 2 + rx) / 3, (ly * 2 + ry) / 3),
            ((lx + rx) / 2 + dx * 2, (ly + ry) / 2 + dy * 2), ((lx + rx * 2) / 3, (ly + ry * 2) / 3),
            (rx + dx * 1.5, ry + dy * 1.5)]
    figure.polygon(left + tips + right[::-1], FAR)


def _leg(figure: Figure, hip: tuple, foot: tuple, knee: float, label: int) -> None:
    fx, fy = hip[0] + foot[0], hip[1] + foot[1]
    mid = ((hip[0] + fx) / 2 + knee, (hip[1] + fy) / 2)
    figure.limb([hip, mid, (fx, fy - 0.5)], 2, label)
    figure.pixel(fx + 1.5, fy, label)


def _eyes(figure: Figure, cx: float, cy: float, style: str) -> None:
    x, y = round(cx), round(cy)
    if style == "open":
        figure.pixel(x, y, EYE)
        figure.pixel(x + 2, y, EYE)
    elif style == "wide":
        for ex in (x, x + 2):
            figure.pixel(ex, y - 1, EYE)
            figure.pixel(ex, y, EYE)
    elif style == "closed":
        figure.pixel(x + 1, y + 1, EYE)
    elif style != "none":
        raise ValueError(f"unknown eye style {style!r}; use open, wide, closed or none")


GROUND = 24  # a foot offset of GROUND - hip_y puts the sole on the frame's bottom row


def player_frames() -> list:
    p = player_pose

    def stand(hip_y: float, back_x: float = -0.5, front_x: float = 0.5) -> dict:
        return {"hip": (11.5, hip_y), "back_foot": (back_x, GROUND - hip_y), "front_foot": (front_x, GROUND - hip_y)}

    idle = [p(**stand(19), cape_angle=30 + 4 * math.sin(i / 4 * math.tau), cape_phase=i * 0.8,
              torso=5 - 0.5 * (i >= 2), hood_tip=(-5 - 0.5 * math.sin(i / 4 * math.tau), -6 + 0.5 * (i == 2)))
            for i in range(4)]

    run = []
    for i in range(6):
        phase = i / 6 * math.tau
        hip_y = 19 - abs(math.sin(phase)) * 0.8
        legs = [(3 * math.cos(a), GROUND - hip_y - max(0.0, math.sin(a)) * 2.5) for a in (phase + math.pi, phase)]
        run.append(p(hip=(11.5, hip_y), lean=2.0, head=(1, -3.5), hood_tip=(-7, -4 + math.sin(phase)),
                     back_foot=legs[0], front_foot=legs[1], knee=1.0, hem=(4, 3),
                     cape_angle=76 + 8 * math.sin(phase), cape_len=9, cape_width=1.6, cape_wave=1.0,
                     cape_phase=phase * 2))

    jump = [p(hip=(11.5, 17.5), torso=6, back_foot=(-1, 4), front_foot=(1.5, 3), knee=1.5, hem=(3.5, 3),
              cape_angle=8, cape_len=9, cape_wave=0.4, hood_tip=(-6.5, -2.5)),
            p(hip=(11.5, 17.5), torso=5.5, back_foot=(-1, 4), front_foot=(1.5, 3.5), knee=1.5,
              cape_angle=25, cape_len=8, cape_wave=0.8, cape_phase=1.0, hood_tip=(-6, -4))]

    fall = [p(hip=(11.5, 18), back_foot=(-1, 5), front_foot=(1.5, 4.5), hem=(5, 5), cape_angle=140,
              cape_len=8, cape_wave=0.8, hood_tip=(-3.5, -8)),
            p(hip=(11.5, 18), back_foot=(-1.5, 5), front_foot=(2, 4.5), hem=(5.5, 5), cape_angle=150,
              cape_len=9, cape_wave=1.0, cape_phase=1.5, hood_tip=(-3, -8.5))]

    attack_side = [
        p(**stand(19, -2, 1.5), lean=-1, hand=(-3, 1), blade=(-150, 5), cape_angle=25, hood_tip=(-4.5, -6.5)),
        p(**stand(19, -2.5, 2.5), lean=2.5, hand=(3, 0.5), blade=(0, 5), smear=(-1, 1, 8, -75, 70, 3),
          cape_angle=55, cape_phase=1, hood_tip=(-7, -4)),
        p(**stand(19, -2.5, 2.5), lean=2, hand=(3, 4), blade=(60, 5), smear=(-1, 1, 8, 25, 80, 1),
          cape_angle=45, cape_phase=2, hood_tip=(-6.5, -5)),
    ]
    attack_up = [
        p(**stand(19.5), torso=4.5, hand=(2, 3), blade=(150, 4), cape_angle=30),
        p(**stand(18.5), torso=5.5, head=(0, -3.5), hand=(0.5, -6), blade=(-90, 5), smear=(0, -6, 7, 200, 340, 3),
          cape_angle=15, cape_len=7, hood_tip=(-6.5, -3)),
        p(**stand(18.5), torso=5.5, hand=(-1.5, -5), blade=(-125, 5), smear=(0, -6, 7, 205, 255, 1),
          cape_angle=20, cape_phase=1, hood_tip=(-6, -4)),
    ]
    attack_down = [
        p(hip=(11.5, 15), torso=5, hand=(1, -5), blade=(-90, 5), back_foot=(-1.5, 4), front_foot=(1.5, 3.5),
          knee=1.5, cape_angle=120, hood_tip=(-4, -7.5)),
        p(hip=(11.5, 14), torso=5, hand=(1, 5), blade=(90, 5), smear=(0, 7, 7, 20, 160, 3),
          back_foot=(-1.5, 3.5), front_foot=(2, 3), knee=1.5, cape_angle=150, cape_phase=1, hood_tip=(-3.5, -8)),
        p(hip=(11.5, 14), torso=5, hand=(2, 5), blade=(60, 5), smear=(0, 7, 7, 25, 75, 1),
          back_foot=(-1.5, 4), front_foot=(2, 3.5), knee=1.5, cape_angle=140, cape_phase=2, hood_tip=(-4, -7.5)),
    ]
    dash = [
        p(**stand(20, -2, 1.5), torso=4, lean=-0.5, cape_angle=25, hood_tip=(-5, -5)),
        p(hip=(12.5, 19), torso=4.5, lean=4.5, head=(1.5, -3), back_foot=(-5, 3.5), front_foot=(-2.5, 4),
          hem=(6, 2), cape_angle=88, cape_len=11, cape_width=1.5, cape_wave=0.5, cape_phase=0.5,
          hood_tip=(-8, -3), trail=2),
        p(hip=(12.5, 19), torso=4.5, lean=4.5, head=(1.5, -3), back_foot=(-5, 3.5), front_foot=(-2.5, 4),
          hem=(6, 2), cape_angle=92, cape_len=11, cape_width=1.5, cape_wave=0.7, cape_phase=2,
          hood_tip=(-8, -2), trail=1),
    ]
    hurt = [
        p(**stand(19, -1.5, 1.5), lean=-1.5, head=(-1, -3), hand=(-1, -4), eyes="wide", cape_angle=-15,
          hood_tip=(-2, -8)),
        p(**stand(19), lean=-1, head=(-0.5, -3.5), eyes="wide", cape_angle=-5, cape_phase=1, hood_tip=(-3.5, -7.5)),
    ]
    heal = [
        p(**stand(20, -1.5, 1.5), torso=4.5, head=(1, -3), eyes="closed", cape_angle=5, hood_tip=(-5, -5.5)),
        p(**stand(20.5, -1.5, 1.5), torso=4, head=(1, -3), eyes="closed", cape_angle=-10, cape_width=3,
          hood_tip=(-5, -5), motes=((5, 19), (19, 17))),
        p(**stand(20.5, -1.5, 1.5), torso=4, head=(1, -3), eyes="open", cape_angle=-10, cape_width=3,
          hood_tip=(-5, -5), motes=((5, 15), (19, 12), (16, 20))),
        p(**stand(20, -1.5, 1.5), torso=4.5, head=(1, -3), eyes="wide", cape_angle=5, hood_tip=(-5, -5.5),
          motes=((6, 10), (18, 7))),
    ]
    death = [
        hurt[0],
        p(**stand(20.5, -2, 1.5), torso=4.5, lean=-1, head=(0, -3), eyes="wide", cape_angle=-10, hood_tip=(-3, -7.5)),
        p(**stand(21.5, -2.5, 2), torso=3.5, lean=1.5, head=(2, -2), eyes="open", cape_angle=15, knee=0,
          hood_tip=(-6, -5)),
        p(hip=(10, 21.5), torso=3, lean=4, head=(3, 0), eyes="closed", cape_angle=65, cape_len=8,
          back_foot=(-3.5, 2.5), front_foot=(-1.5, 2.5), knee=0, hood_tip=(-6, -2)),
        "dissolve:0.45",
        "dissolve:0.85",
    ]
    return [idle, run, jump, fall, attack_side, attack_up, attack_down, dash, hurt, heal, death]


def render_sheet(name: str, rows: list, anims: list, frame: int, draw, palette: dict) -> Image.Image:
    """One row per animation; a "dissolve:<amount>" frame erodes the frame before it."""
    sheet = Image.new("RGBA", (frame * max(count for _, count in anims), frame * len(anims)), (0, 0, 0, 0))
    for row, ((anim, count), frames) in enumerate(zip(anims, rows, strict=True)):
        if len(frames) != count:
            raise ValueError(f"{name} row {anim} has {len(frames)} frames, the contract says {count}")
        last = None
        for col, pose in enumerate(frames):
            if isinstance(pose, str):
                image = _dissolve(last, float(pose.split(":")[1]), seed=row * 100 + col)
            else:
                image = draw(pose).render(palette)
            sheet.paste(image, (col * frame, row * frame))
            last = image
    return sheet


# --- Lantern bearer ---------------------------------------------------------------------

BEARER_FRAME = 32
BEARER_ANIMS = [("walk", 6), ("stunned", 3), ("death", 5)]
BEARER_REST = {
    "hip": (15.0, 23.0), "lean": 1.5, "torso": 8.0, "back_foot": (-1.0, 8.0), "front_foot": (1.0, 8.0),
    "knee": 1.0, "hat_tilt": 8.0, "hand": (6.0, 3.0), "pole": (-25.0, 9.5), "swing": 0.0, "lit": True,
    "dropped": None, "hat": None, "stars": (), "hem_sway": 0.0,
}


def bearer_pose(**changes) -> dict:
    unknown = changes.keys() - BEARER_REST.keys()
    if unknown:
        raise KeyError(f"unknown pose keys {sorted(unknown)}; allowed: {sorted(BEARER_REST)}")
    return BEARER_REST | changes


def draw_bearer(pose: dict) -> Figure:
    """A stooped lamplighter in a wide-brimmed hat, holding his lantern out on a pole."""
    figure = Figure(BEARER_FRAME, BEARER_FRAME)
    hx, hy = pose["hip"]
    sx, sy = hx + pose["lean"], hy - pose["torso"]
    sway = pose["hem_sway"]

    _leg(figure, (hx - 1.5, hy - 1), pose["back_foot"], pose["knee"], FAR)
    _leg(figure, (hx + 1.5, hy - 1), pose["front_foot"], pose["knee"], NEAR)
    figure.polygon([(sx - 3, sy - 1), (sx + 3, sy - 1), (sx + 4, sy + 2), (hx + 5 + sway, hy + 1),
                    (hx + 2 + sway, hy), (hx - 1 + sway, hy + 2), (hx - 4 + sway, hy + 1), (hx - 6 + sway, hy + 2),
                    (sx - 5, sy + 3)], NEAR)
    figure.ellipse(sx - 2.5, sy + 0.5, 3, 2.5, NEAR)  # the stoop

    cx, cy = sx + 3, sy - 4
    figure.limb([(sx + 1, sy), (cx - 0.5, cy + 1)], 2, NEAR)
    figure.ellipse(cx, cy, 2, 2, NEAR)
    if pose["hat"] is None:
        _hat(figure, cx - 0.5, cy - 1.5, pose["hat_tilt"])
    else:
        _hat(figure, *pose["hat"])

    if pose["dropped"] is None:
        shoulder = (sx + 2, sy + 1)
        hand = (sx + pose["hand"][0], sy + pose["hand"][1])
        figure.limb([shoulder, hand], 2, NEAR)
        angle, length = pose["pole"]
        dx, dy = rotate(1, 0, angle)
        butt = (hand[0] - dx * 4, hand[1] - dy * 4)
        tip = (hand[0] + dx * (length - 4), hand[1] + dy * (length - 4))
        figure.limb([butt, tip], 1, NEAR)
        figure.limb([tip, (tip[0] + pose["swing"] * 0.5, tip[1] + 2)], 1, NEAR)
        _lantern(figure, tip[0] + pose["swing"], tip[1] + 3, pose["lit"])
    else:
        _lantern(figure, *pose["dropped"], lit=False)
    figure.pixel(cx + 1, cy + 1, FLAME if pose["lit"] else FAR)
    for x, y in pose["stars"]:
        figure.pixel(x, y, EYE)
    return figure


def _hat(figure: Figure, x: float, y: float, tilt: float) -> None:
    brim = [(-6.5, -0.5), (6.5, 0.5), (6.5, 1.5), (-6.5, 1)]
    crown = [(-2.5, 0.5), (-2, -3.5), (0, -4.5), (2.5, -3.5), (3, 0.5)]
    for shape in (brim, crown):
        figure.polygon([(x + px, y + py) for px, py in (rotate(*point, tilt) for point in shape)], NEAR)


def _lantern(figure: Figure, x: float, top: float, lit: bool) -> None:
    figure.polygon([(x - 1, top - 1), (x + 1, top - 1), (x + 2, top), (x + 2, top + 4), (x + 1, top + 5),
                    (x - 1, top + 5), (x - 2, top + 4), (x - 2, top)], NEAR)
    figure.polygon([(x - 1, top + 1), (x + 1, top + 1), (x + 1, top + 3), (x - 1, top + 3)], FLAME if lit else FAR)
    if lit:
        figure.pixel(x, top + 2, CORE)


def bearer_frames() -> list:
    b = bearer_pose
    ground = BEARER_FRAME - 1

    walk = []
    for i in range(6):
        phase = i / 6 * math.tau
        hip_y = 23 - abs(math.sin(phase)) * 0.8
        legs = [(3 * math.cos(a), ground + 1 - (hip_y - 1) - max(0.0, math.sin(a)) * 2) for a in (phase + math.pi, phase)]
        walk.append(b(hip=(15, hip_y), back_foot=legs[0], front_foot=legs[1], hem_sway=math.sin(phase) * 1.2,
                      pole=(-25 + math.sin(phase) * 3, 9.5), swing=-math.sin(phase - 0.8) * 1.5,
                      hat_tilt=8 + math.sin(phase) * 2))
    stand = {"back_foot": (-1.5, 8), "front_foot": (1.5, 8)}
    stunned = [b(**stand, lean=3, torso=7, hip=(15, 23.5), hat_tilt=24, hand=(5, 5), pole=(10, 9.5), lit=False,
                 swing=s, stars=stars)
               for s, stars in ((1, ((15, 6), (23, 8))), (0, ((18, 5), (24, 7))), (-1, ((21, 5), (14, 7))))]
    death = [
        b(**stand, lean=-1, torso=8.5, hip=(15, 22.5), hat_tilt=-12, pole=(-45, 9.5), lit=False, swing=-2),
        b(hip=(15, 25), lean=2, torso=7, back_foot=(-3, 6), front_foot=(2.5, 5), knee=2, hat_tilt=20,
          lit=False, dropped=(27, 25)),
        b(hip=(14, 28), lean=4, torso=5, back_foot=(-4, 3), front_foot=(-1, 3), knee=0,
          hat=(25, 29, 170), lit=False, dropped=(28, 25)),
        "dissolve:0.4",
        "dissolve:0.8",
    ]
    return [walk, stunned, death]


def _dissolve(image: Image.Image, amount: float, seed: int) -> Image.Image:
    """Erodes a frame in 2x2 flakes that drift up, so the body crumbles into darkness."""
    rng = random.Random(seed)
    src = image.load()
    out = Image.new("RGBA", image.size, (0, 0, 0, 0))
    dst = out.load()
    w, h = image.size
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            if rng.random() < amount:
                lift = int(rng.random() * amount * 6)
                for dy in (0, 1):
                    for dx in (0, 1):
                        if rng.random() < 0.5 and y + dy - lift >= 0 and src[x + dx, y + dy][3]:
                            dst[x + dx, y + dy - lift] = src[x + dx, y + dy]
                continue
            for dy in (0, 1):
                for dx in (0, 1):
                    if src[x + dx, y + dy][3]:
                        dst[x + dx, y + dy] = src[x + dx, y + dy]
    return out


# --- Props --------------------------------------------------------------------------------

PROP_FRAME = 16


def _prop_lantern() -> Figure:
    f = Figure(PROP_FRAME, PROP_FRAME)
    f.arc(8, 4, 2.5, 180, 360, NEAR)
    f.polygon([(5, 5), (11, 5), (11, 6), (5, 6)], NEAR)
    f.polygon([(5, 6), (11, 6), (11, 13), (5, 13)], NEAR)
    f.polygon([(6, 7), (10, 7), (10, 12), (6, 12)], FLAME)
    f.limb([(8, 7), (8, 12)], 1, NEAR)
    f.pixel(7, 10, CORE)
    f.pixel(9, 10, CORE)
    f.polygon([(4, 13), (12, 13), (12, 14), (4, 14)], NEAR)
    return f


def _prop_rail_lamp() -> Figure:
    f = Figure(PROP_FRAME, PROP_FRAME)
    f.polygon([(0, 0), (15, 0), (15, 1), (0, 1)], NEAR)
    f.pixel(5, 2, NEAR)
    f.pixel(10, 2, NEAR)
    f.polygon([(4, 2), (11, 2), (11, 3), (4, 3)], NEAR)
    f.limb([(8, 3), (8, 5)], 1, NEAR)
    f.polygon([(7, 5), (9, 5), (12, 8), (4, 8)], NEAR)
    f.polygon([(5, 8), (11, 8), (10, 12), (6, 12)], FLAME)
    f.polygon([(7, 9), (9, 9), (9, 11), (7, 11)], CORE)
    f.limb([(5, 12), (11, 12)], 1, NEAR)
    f.pixel(8, 13, NEAR)
    return f


def _prop_lever(on: bool) -> Figure:
    f = Figure(PROP_FRAME, PROP_FRAME)
    side = 1 if on else -1
    f.limb([(8, 12), (8 + side * 5, 4)], 1, NEAR)
    f.ellipse(8 + side * 5, 4, 1.5, 1.5, NEAR)
    f.pixel(8 + side * 5, 4, FLAME if on else FAR)
    f.arc(8, 13, 3, 180, 360, NEAR, 2)
    f.polygon([(3, 13), (13, 13), (13, 15), (3, 15)], NEAR)
    f.pixel(8, 14, FLAME if on else FAR)
    return f


def _prop_mirror() -> Figure:
    f = Figure(PROP_FRAME, PROP_FRAME)
    f.ellipse(8, 7, 4.5, 6.5, NEAR)
    f.ellipse(8, 7, 3, 5, EYE)
    f.limb([(6, 6), (9, 3)], 1, FAR)
    f.limb([(7, 10), (10, 7)], 1, FAR)
    f.limb([(8, 13), (8, 14)], 2, NEAR)
    f.polygon([(5, 15), (11, 15), (10, 14), (6, 14)], NEAR)
    return f


def _prop_shutter(open_: bool) -> Figure:
    f = Figure(PROP_FRAME, PROP_FRAME)
    f.polygon([(3, 0), (12, 0), (12, 15), (3, 15)], NEAR)
    f.polygon([(5, 2), (10, 2), (10, 13), (5, 13)], FLAME if open_ else FAR)
    for y in range(3, 13, 3):
        if open_:
            f.limb([(5, y), (10, y)], 1, NEAR)
        else:
            f.polygon([(5, y - 1), (10, y - 1), (10, y), (5, y)], NEAR)
    return f


def _prop_cage() -> Figure:
    """Tiles in both directions: a ShadowCaster repeats it across its polygon."""
    f = Figure(PROP_FRAME, PROP_FRAME, tiling=True)
    f.polygon([(0, 0), (15, 0), (15, 2), (0, 2)], NEAR)
    for x in (1, 5, 9, 13):
        f.limb([(x, 3), (x, 15)], 2, NEAR)
    return f


def _prop_pillar() -> Figure:
    """One drum of a fluted column; repeats vertically."""
    f = Figure(PROP_FRAME, PROP_FRAME, tiling=True)
    f.polygon([(1, 0), (14, 0), (14, 15), (1, 15)], NEAR)
    for x in (4, 8, 11):
        f.limb([(x, 2), (x, 13)], 1, FAR)
    f.limb([(1, 15), (14, 15)], 1, FAR)
    return f


PROPS = [("lantern", _prop_lantern), ("rail_lamp", _prop_rail_lamp), ("lever_off", lambda: _prop_lever(False)),
         ("lever_on", lambda: _prop_lever(True)), ("mirror", _prop_mirror),
         ("shutter_open", lambda: _prop_shutter(True)), ("shutter_closed", lambda: _prop_shutter(False)),
         ("cage", _prop_cage), ("pillar", _prop_pillar)]


def render_props(palette: dict) -> Image.Image:
    sheet = Image.new("RGBA", (PROP_FRAME * len(PROPS), PROP_FRAME), (0, 0, 0, 0))
    for col, (_, draw) in enumerate(PROPS):
        sheet.paste(draw().render(palette), (col * PROP_FRAME, 0))
    return sheet


# --- Slash effect -------------------------------------------------------------------------

SLASH_FRAME = (26, 22)  # the side attack hitbox; rotated in game for up and down swings
# Each frame: rows the swing has reached (top, bottom) and where the inner curve sits; the
# further left it sits, the fatter the crescent.
SLASH_FRAMES = [(0, 13, -2.0), (0, 22, -7.0), (9, 22, -1.0)]


def render_slash(palette: dict) -> Image.Image:
    """A crescent: an ellipse minus the same ellipse shifted back; amber on the outer edge."""
    width, height = SLASH_FRAME
    eye, rim = _rgb(palette["eye"]) + (255,), _rgb(palette["rim"]) + (255,)
    cy = (height - 1) / 2

    def outer(x: float, y: float) -> bool:
        return ((x - 1) / 24) ** 2 + ((y - cy) / 10.6) ** 2 <= 1

    sheet = Image.new("RGBA", (width * len(SLASH_FRAMES), height), (0, 0, 0, 0))
    px = sheet.load()
    for col, (top, bottom, inner_x) in enumerate(SLASH_FRAMES):
        for y in range(top, bottom):
            for x in range(width):
                inner = ((x - inner_x) / 25) ** 2 + ((y - cy) / 9) ** 2 <= 1
                if not outer(x, y) or inner:
                    continue
                edge = not (outer(x + 1, y) and outer(x, y - 1) and outer(x, y + 1))
                px[col * width + x, y] = rim if edge else eye
    return sheet


# --- Tiles --------------------------------------------------------------------------------

TILE = 16


def render_tiles(palette: dict) -> Image.Image:
    """Solid stone, a one-way plank and iron spikes, side by side."""
    c = {k: _rgb(v) for k, v in palette.items()}
    tiles = Image.new("RGBA", (TILE * 3, TILE), (0, 0, 0, 0))
    px = tiles.load()
    rng = random.Random(7)
    # Two courses of bricks, the lower one offset by half a brick so the wall tiles seamlessly.
    for y in range(TILE):
        for x in range(TILE):
            course_y, course_x = y % 8, (x + (8 if y >= 8 else 0)) % TILE
            if course_y == 7 or course_x == 15:
                colour = c["stone_shadow"]
            elif course_y == 0 or course_x == 0:
                colour = c["stone_light"]
            else:
                colour = c["stone"] if rng.random() > 0.08 else c["stone_shadow"]
            px[x, y] = colour + (255,)

    plank = Figure(TILE, TILE, tiling=True)
    plank.polygon([(0, 0), (15, 0), (15, 2), (0, 2)], NEAR)
    for x in (3, 12):
        plank.limb([(x, 3), (x + (2 if x < 8 else -2), 6)], 1, NEAR)
    plank.limb([(0, 3), (15, 3)], 1, FAR)
    tiles.paste(plank.render(palette), (TILE, 0))

    spikes = Figure(TILE, TILE, tiling=True)
    spikes.polygon([(0, 13), (15, 13), (15, 15), (0, 15)], NEAR)
    for base_x, height in ((3, 10), (8, 13), (13, 10)):
        spikes.polygon([(base_x - 2.5, 13), (base_x, 13 - height), (base_x + 2.5, 13)], NEAR)
    tiles.paste(spikes.render(palette), (TILE * 2, 0))
    return tiles


# --- Backgrounds --------------------------------------------------------------------------

BG_SIZE = (480, 270)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def _rgb(hex_colour: str) -> tuple:
    return tuple(int(hex_colour[i:i + 2], 16) for i in (1, 3, 5))


def _ramp(t: float, colours: list, x: int, y: int):
    """Ordered dithering between neighbouring colours: smooth gradients from a few flat tones."""
    t = min(max(t, 0.0), 1.0) * (len(colours) - 1)
    index = min(int(t), len(colours) - 2)
    return colours[index + 1] if t - index > (BAYER[y % 4][x % 4] + 0.5) / 16 else colours[index]


class Layer:
    """An RGBA canvas that wraps horizontally, so every layer tiles for Parallax2D."""

    def __init__(self, palette: dict, opaque: bool):
        self.c = {k: _rgb(v) for k, v in palette.items()}
        self.image = Image.new("RGBA", BG_SIZE, (0, 0, 0, 255 if opaque else 0))
        self.px = self.image.load()
        self.width, self.height = BG_SIZE

    def put(self, x: int, y: int, colour: tuple, alpha: int = 255) -> None:
        if not 0 <= y < self.height:
            return
        x %= self.width
        if alpha == 255:
            self.px[x, y] = colour + (255,)
            return
        r, g, b, a = self.px[x, y]
        if a == 0:
            self.px[x, y] = colour + (alpha,)
            return
        k = alpha / 255
        self.px[x, y] = (round(r + (colour[0] - r) * k), round(g + (colour[1] - g) * k),
                         round(b + (colour[2] - b) * k), max(a, alpha))

    def fill(self, x0: int, y0: int, x1: int, y1: int, colour: tuple) -> None:
        for y in range(y0, y1):
            for x in range(x0, x1):
                self.put(x, y, colour)

    def lancet(self, cx: int, top: int, bottom: int, half: int, colour: tuple) -> None:
        """A pointed gothic opening: straight sides under an ogive made of two arcs."""
        spring = top + half * 2
        for y in range(top, bottom):
            if y >= spring:
                w = half
            else:
                # Each side of the ogive is an arc of radius 2*half centred on the opposite side.
                dy = spring - y
                w = int(math.sqrt(max(0.0, (2 * half) ** 2 - dy ** 2)) - half)
            for x in range(cx - w, cx + w + 1):
                self.put(x, y, colour)

    def save(self, path: Path) -> None:
        self.image.save(path)


def render_bg_far(palette: dict) -> Image.Image:
    layer = Layer(palette, opaque=True)
    c = layer.c
    haze = [c["haze_top"], c["haze_high"], c["haze_mid"], c["haze_low"], c["haze_floor"]]
    for y in range(layer.height):
        for x in range(layer.width):
            layer.put(x, y, _ramp(y / (layer.height - 1), haze, x, y))

    rose = (240, 92, 44)
    halo = [None, c["halo_1"], c["halo_2"], c["halo_3"]]
    for y in range(layer.height):
        for x in range(layer.width):
            d = math.hypot(x - rose[0], y - rose[1])
            if rose[2] < d < 130:
                colour = _ramp(((130 - d) / (130 - rose[2])) ** 1.6, halo, x, y)
                if colour is not None:
                    layer.put(x, y, colour)

    # The far wall: buttresses and tall lancets between them.
    for bx in range(0, layer.width, 80):
        layer.fill(bx - 6, 30, bx + 6, layer.height, c["wall_far"])
        layer.lancet(bx, 14, 40, 6, c["wall_far"])
    for lx in (40, 120, 360, 440):
        layer.lancet(lx, 46, 150, 9, c["wall_far"])
        _stained_lancet(layer, lx, 50, 146, 6, seed=lx)
    _rose_window(layer, *rose)
    _shafts(layer, [(40, 150), (120, 150), (240, 136), (360, 150), (440, 150)])
    return layer.image


def _stained_lancet(layer: Layer, cx: int, top: int, bottom: int, half: int, seed: int) -> None:
    c = layer.c
    rng = random.Random(seed)
    layer.lancet(cx, top, bottom, half, c["silhouette"])
    panes = [c["glass_dark"], c["glass"], c["glass"], c["glass_light"], c["glass_teal"]]
    for y0 in range(top + 2, bottom - 1, 6):
        for side in (-1, 1):
            colour = rng.choice(panes)
            for y in range(y0, min(y0 + 5, bottom - 1)):
                spring = top + half * 2
                w = half - 1 if y >= spring else int(math.sqrt(max(0.0, (2 * half) ** 2 - (spring - y) ** 2)) - half) - 1
                for x in range(1, w + 1):
                    layer.put(cx + side * x, y, colour)
    layer.fill(cx, top + 1, cx + 1, bottom, c["silhouette"])


def _rose_window(layer: Layer, cx: int, cy: int, radius: int) -> None:
    c = layer.c
    sectors = 12
    for y in range(cy - radius, cy + radius + 1):
        for x in range(cx - radius, cx + radius + 1):
            d = math.hypot(x - cx, y - cy)
            if d > radius:
                continue
            angle = (math.degrees(math.atan2(y - cy, x - cx)) + 360) % 360
            sector = angle / (360 / sectors)
            foil_angle = math.radians((int(sector) + 0.5) * 360 / sectors)
            foil = math.hypot(x - cx - math.cos(foil_angle) * radius * 0.62, y - cy - math.sin(foil_angle) * radius * 0.62)
            if 3.2 < foil < 4.4:
                colour = c["silhouette"]  # a quatrefoil ring in each petal
            elif foil <= 3.2:
                colour = c["glass_light"]
            elif d > radius - 3 or d < 3:
                colour = c["silhouette"] if d > radius - 3 else c["glass_light"]
            elif abs(sector - round(sector)) * (360 / sectors) * math.radians(1) * d < 1.0:
                colour = c["silhouette"]  # tracery spokes
            elif abs(d - radius * 0.45) < 1.2 or abs(d - radius * 0.78) < 1.0:
                colour = c["silhouette"]  # tracery rings
            elif d < radius * 0.45:
                colour = c["glass_light"] if (int(sector) % 2) else c["flame_core"]
            elif d < radius * 0.78:
                colour = c["glass"] if int(sector) % 3 else c["glass_teal"]
            else:
                colour = c["glass_dark"] if int(sector) % 2 else c["glass"]
            layer.put(x, y, colour)


def _shafts(layer: Layer, sources: list) -> None:
    """Dust-lit beams falling to the lower left, fading with distance."""
    shaft = layer.c["shaft"]
    for sx, sy in sources:
        for y in range(sy, layer.height):
            depth = (y - sy) / (layer.height - sy)
            offset = int((y - sy) * 0.45)
            half = 7 + int(depth * 14)
            for x in range(sx - offset - half, sx - offset + half):
                edge = 1 - abs(x - (sx - offset)) / half
                strength = min(1.0, edge * 1.6) * (1 - depth) ** 0.7
                if strength * 16 > BAYER[y % 4][x % 4] + 0.5:
                    layer.put(x, y, shaft, 30 + int(strength * 30))


def render_bg_mid(palette: dict) -> Image.Image:
    layer = Layer(palette, opaque=False)
    c = layer.c
    wall, rim = c["wall_mid"], c["rim_far"]
    pillar_xs = (0, 160, 320)
    for px in pillar_xs:
        layer.fill(px - 14, 0, px + 14, layer.height, wall)
        layer.fill(px - 18, 150, px + 18, 158, wall)  # capital band
        layer.fill(px - 20, 238, px + 20, layer.height, wall)  # plinth
        for y in range(0, layer.height):
            layer.put(px + 13, y, rim)
            for x in (px - 6, px + 2, px + 9):
                layer.put(x, y, c["stone"])
    # Arches spring from pillar to pillar.
    span = pillar_xs[1] - pillar_xs[0]
    for px in pillar_xs:
        mid = px + span // 2
        for y in range(0, 60):
            for x in range(px, px + span):
                dx = abs(x - mid)
                # Inside of the ogive is open; the stone above it stays.
                open_ = dx < span // 2 - 14 and y > 60 - int(math.sqrt(max(0.0, (span * 0.62) ** 2 - (dx + span * 0.12) ** 2)) * 0.55)
                if not open_:
                    layer.put(x, y, wall)
    for px in pillar_xs:
        mid = px + span // 2
        _chain_with_censer(layer, mid + 50, 0, 70 + (px // 80) * 9)
    _reliquary_shelf(layer, 0, 222)
    layer.fill(0, 246, layer.width, layer.height, wall)
    return layer.image


def _chain_with_censer(layer: Layer, x: int, top: int, length: int) -> None:
    c = layer.c
    for y in range(top, top + length):
        layer.put(x + (1 if (y // 2) % 2 else 0), y, c["silhouette"])
    y = top + length
    for dy, half in enumerate((1, 3, 4, 4, 3, 2)):
        for dx in range(-half, half + 1):
            layer.put(x + dx, y + dy, c["silhouette"])
    layer.put(x - 1, y + 2, c["flame"])
    layer.put(x + 1, y + 2, c["flame"])
    layer.put(x, y + 3, c["flame_core"])


def _reliquary_shelf(layer: Layer, x0: int, y: int) -> None:
    """A long shelf of reliquary boxes and candles, lit from within."""
    c = layer.c
    rng = random.Random(11)
    layer.fill(x0, y + 10, x0 + layer.width, y + 13, c["wall_mid"])
    x = x0
    while x < x0 + layer.width - 10:
        kind = rng.random()
        if kind < 0.45:
            w, h = rng.choice(((8, 9), (10, 7), (6, 10)))
            layer.fill(x, y + 10 - h, x + w, y + 10, c["wall_mid"])
            layer.fill(x + 2, y + 10 - h + 2, x + w - 2, y + 10 - h + 4, c["glass_dark"])
            x += w + rng.randint(2, 5)
        else:
            h = rng.randint(3, 7)
            layer.fill(x, y + 10 - h, x + 2, y + 10, c["stone_light"])
            layer.put(x, y + 9 - h, c["flame"])
            layer.put(x + 1, y + 8 - h, c["flame_core"])
            for gx in range(-3, 5):
                for gy in range(-3, 3):
                    if abs(gx) + abs(gy) < 4 and (gx, gy) != (0, 0):
                        layer.put(x + gx, y + 9 - h + gy, c["glass"], 40)
            x += rng.randint(4, 9)


def render_bg_near(palette: dict) -> Image.Image:
    layer = Layer(palette, opaque=False)
    c = layer.c
    rng = random.Random(23)
    dark = c["stone_shadow"]
    # Low mist banks, thicker toward the floor.
    for y in range(170, layer.height):
        depth = (y - 170) / (layer.height - 170)
        for x in range(layer.width):
            wave = math.sin(x / 37 + y / 13) * 0.25 + math.sin(x / 91 - y / 29) * 0.35
            density = depth * 0.9 + wave * depth
            if density * 16 > BAYER[y % 4][x % 4] + 0.5 + 4:
                layer.put(x, y, c["mist"], 70)
    # Foreground chains and a broken arch rib hanging from the dark above.
    for x, length in ((30, 120), (34, 96), (300, 150), (420, 60)):
        for y in range(0, length):
            layer.put(x + (1 if (y // 3) % 2 else 0), y, dark)
            layer.put(x + (1 if (y // 3) % 2 else 0) + 1, y, dark)
    for x in range(140, 260):
        thickness = 10 + int(6 * math.sin((x - 140) / 120 * math.pi))
        for y in range(0, thickness + int(3 * math.sin(x / 7))):
            layer.put(x, y, dark)
    for _ in range(40):
        layer.put(rng.randrange(layer.width), rng.randrange(60, 230), c["glass_light"], 160)
    return layer.image


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT, help="directory for the PNGs")
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    palette = PALETTES["reliquary"]
    render_sheet("player", player_frames(), PLAYER_ANIMS, PLAYER_FRAME, draw_player, palette).save(out / "player.png")
    render_sheet("lantern_bearer", bearer_frames(), BEARER_ANIMS, BEARER_FRAME, draw_bearer, palette).save(
        out / "lantern_bearer.png")
    render_props(palette).save(out / "props.png")
    render_tiles(palette).save(out / "tiles.png")
    render_slash(palette).save(out / "slash.png")
    render_bg_far(palette).save(out / "bg_reliquary_far.png")
    render_bg_mid(palette).save(out / "bg_reliquary_mid.png")
    render_bg_near(palette).save(out / "bg_reliquary_near.png")


if __name__ == "__main__":
    main()
