"""Generates the shadow-puppet sprite sheets and parallax backgrounds.

    python tools/art/generate.py [--out godot/assets/sprites]

Sheet layouts are a contract with the game; see godot/assets/sprites/README.md.
"""

import argparse
import math
import random
from pathlib import Path

from PIL import Image

from silhouette import CORE, EYE, FAR, FLAME, NEAR, Figure, rotate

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

PLAYER_FRAME = 32
PLAYER_ANIMS = [("idle", 6), ("run", 8), ("jump", 3), ("fall", 3), ("land", 3), ("attack_side", 5),
                ("attack_up", 5), ("attack_down", 5), ("dash", 4), ("hurt", 3), ("heal", 6), ("steal", 4),
                ("shadow_power", 4), ("death", 8)]


# --- The Shadow -------------------------------------------------------------------------

GROUND = 31  # the frame's bottom row, where the soles rest
THIGH, SHIN = 3.0, 3.0

PLAYER_REST = {
    "hip": (15.5, 27.5), "lean": 0.0, "torso": 8.0, "head": (0.5, -3.5),
    # The hood's two tips, from the head's centre: the upper one and the one trailing behind.
    "hood": ((-4.5, -6.5), (-8.0, -3.0)),
    "hem": (5.0, 5.0),
    # Each cape panel: (angle, length, curl, phase). Angle 0 hangs down, 90 streams straight back.
    "cape_far": (24.0, 15.0, 10.0, 0.0), "cape_near": (14.0, 14.0, 6.0, 1.5), "cape_wave": 0.5, "cape_width": 2.5,
    "feet": ((13.5, GROUND), (17.5, GROUND)),
    "hand": None, "far_hand": None, "blade": None, "eyes": "open", "motes": (), "trail": 0,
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
    shoulder = (sx + 1, sy + 1.5)
    far_foot, near_foot = pose["feet"]

    for i in range(pose["trail"]):
        y = sy + 1 + i * 3
        figure.limb([(sx - 7 - i * 2, y), (sx - 13 - i * 2, y)], 1, FAR)
    _cape_panel(figure, (sx - 1.5, sy), pose["cape_far"], pose["cape_wave"], pose["cape_width"], FAR)
    _shadow_leg(figure, (hx - 1.5, hy - 1), far_foot, FAR)
    if pose["far_hand"] is not None:
        figure.limb([(sx - 0.5, sy + 1.5), (sx + pose["far_hand"][0], sy + 1.5 + pose["far_hand"][1])], 1, FAR)
    _cape_panel(figure, (sx - 1, sy + 0.5), pose["cape_near"], pose["cape_wave"], pose["cape_width"] - 1, NEAR)
    _shadow_leg(figure, (hx + 1.5, hy - 1), near_foot, NEAR)

    # A robe flaring from the neck to a ragged hem above the knees.
    back, front = pose["hem"]
    figure.polygon([(sx - 2, sy - 0.5), (sx + 2, sy - 0.5), (hx + front, hy), (hx + front - 1.5, hy + 1),
                    (hx + front - 3, hy + 0.3), (hx, hy + 1), (hx - back + 3, hy + 0.3), (hx - back + 1.5, hy + 1),
                    (hx - back, hy)], NEAR)
    figure.ellipse(cx, cy, 4, 3, NEAR)
    figure.polygon([(cx - 3, cy + 1), (cx + 3.5, cy + 1), (sx + 2, sy), (sx - 2, sy)], NEAR)
    _hood_tips(figure, cx, cy, pose["hood"])

    if pose["hand"] is not None:
        hand = (shoulder[0] + pose["hand"][0], shoulder[1] + pose["hand"][1])
        figure.limb([shoulder, hand], 1, NEAR)
        if pose["blade"] is not None:
            angle, length = pose["blade"]
            bx, by = rotate(length, 0, angle)
            gx, gy = rotate(0, 1, angle)
            # Pale like the eyes, so a 1 px blade still reads against the dark.
            figure.limb([(hand[0] + bx / length, hand[1] + by / length), (hand[0] + bx, hand[1] + by)], 1, EYE)
            figure.limb([(hand[0] - gx, hand[1] - gy), (hand[0] + gx, hand[1] + gy)], 1, NEAR)  # the guard
    for mx, my in pose["motes"]:
        figure.pixel(mx, my, EYE)
    _shadow_eyes(figure, cx, cy, pose["eyes"])
    return figure


def _hood_tips(figure: Figure, cx: float, cy: float, tips: tuple) -> None:
    """The Shadow's signature: two points rising from the hood, 2 px thick up to a 1 px point."""
    for (base_x, base_y), (tip_x, tip_y) in zip(((0.5, -2.5), (-2.5, -1.5)), tips):
        mid = (cx + base_x + (tip_x - base_x) * 0.6, cy + base_y + (tip_y - base_y) * 0.6)
        figure.limb([(cx + base_x, cy + base_y), mid], 2, NEAR)
        figure.limb([mid, (cx + tip_x, cy + tip_y)], 1, NEAR)


def _cape_panel(figure: Figure, root: tuple, panel: tuple, wave: float, width: float, label: int) -> None:
    """One of the two cloth panels hanging from the shoulders. The curl bends the cloth further
    back toward the hem and the wave ripples it, so each frame has its own shape."""
    angle, length, curl, phase = panel
    steps = 8
    x, y = root
    spine, directions = [(x, y)], []
    for i in range(steps):
        t = (i + 0.5) / steps
        dx, dy = rotate(0, 1, angle + curl * t + math.sin(phase + t * 4.5) * wave * 25 * t)
        directions.append((dx, dy))
        x, y = x + dx * length / steps, y + dy * length / steps
        if y > GROUND:  # cloth that reaches the floor drags along it behind the feet
            x, y = x - (y - GROUND), GROUND
        spine.append((x, y))
    directions.append(directions[-1])
    left, right = [], []
    for i, ((x, y), (dx, dy)) in enumerate(zip(spine, directions)):
        half = 0.5 + width * i / steps
        left.append((x - dy * half, y + dx * half))
        right.append((x + dy * half, y - dx * half))
    (lx, ly), (rx, ry), (ex, ey) = left[-1], right[-1], spine[-1]
    dx, dy = directions[-1]
    # Two ragged points at the hem make it read as torn cloth, not a paddle.
    hem = [(lx + dx * 2.5, ly + dy * 2.5), (ex - dx * 0.5, ey - dy * 0.5), (rx + dx * 1.5, ry + dy * 1.5)]
    figure.polygon(left + hem + right[::-1], label)


def _shadow_leg(figure: Figure, hip: tuple, foot: tuple, label: int) -> None:
    """Two-bone leg with the knee bent forward; the sole is a 2 px foot pointing ahead."""
    fx, fy = foot
    ankle = (fx, fy - 1)
    dx, dy = ankle[0] - hip[0], ankle[1] - hip[1]
    reach = math.hypot(dx, dy)
    if reach >= THIGH + SHIN:
        knee = ((hip[0] + ankle[0]) / 2, (hip[1] + ankle[1]) / 2)
    else:
        bend = math.acos((THIGH ** 2 + reach ** 2 - SHIN ** 2) / (2 * THIGH * reach))
        base = math.atan2(dy, dx)
        knee = (hip[0] + math.cos(base - bend) * THIGH, hip[1] + math.sin(base - bend) * THIGH)
    figure.limb([hip, knee, ankle], 2 if label == NEAR else 1, label)
    figure.limb([(fx, fy), (fx + 1.5, fy)], 1, label)


def _shadow_eyes(figure: Figure, cx: float, cy: float, style: str) -> None:
    x, y = cx + 0.5, cy
    if style == "open":
        figure.pixel(x, y, EYE)
        figure.pixel(x + 2, y, EYE)
    elif style == "wide":
        for ex in (x, x + 2):
            figure.pixel(ex, y - 1, EYE)
            figure.pixel(ex, y, EYE)
    elif style == "fierce":  # slanted toward the target
        figure.pixel(x, y - 1, EYE)
        figure.pixel(x + 2, y, EYE)
    elif style == "closed":
        figure.limb([(x, y + 1), (x + 2, y + 1)], 1, EYE)
    elif style != "none":
        raise ValueError(f"unknown eye style {style!r}; use open, wide, fierce, closed or none")


def player_frames() -> list:
    p = player_pose

    def stand(hip_y: float = 27.5, far_x: float = 13.5, near_x: float = 17.5) -> dict:
        return {"hip": (15.5, hip_y), "feet": ((far_x, GROUND), (near_x, GROUND))}

    swept = ((-6.5, -4.5), (-9.5, -1.0))  # hood tips blown back by speed
    lifted = ((-4.5, -8.0), (-8.0, -5.5))  # hood tips floating up as the body drops

    idle = []
    for i in range(6):
        breath = math.sin(i / 6 * math.tau)
        idle.append(p(**stand(), torso=8 + 0.5 * breath,
                      hood=((-4.5 - 0.5 * breath, -6.5 + 0.5 * breath), (-8 - 0.3 * breath, -3 + 0.5 * breath)),
                      cape_far=(24 + 3 * breath, 15, 10, i * 1.05), cape_near=(14 + 3 * breath, 14, 6, 1.5 + i * 1.05),
                      eyes="none" if i == 4 else "open"))

    run = []
    for i in range(8):
        phase = i / 8 * math.tau
        stride = [15 + 5.5 * math.cos(a) for a in (phase + math.pi, phase)]
        lift = [max(0.0, math.sin(a)) * 3.5 for a in (phase + math.pi, phase)]
        flap = math.sin(phase * 2)
        run.append(p(hip=(14.5, 25.5 - abs(math.sin(phase))), lean=3.5, torso=7, head=(1.0, -3.0),
                     feet=((stride[0], GROUND - lift[0]), (stride[1], GROUND - lift[1])),
                     hood=((-6.5, -4.5 + 0.6 * flap), (-9.5, -1 + 0.8 * math.sin(phase * 2 + 1))),
                     cape_far=(102 + 6 * flap, 13, -8, phase * 2),
                     cape_near=(78 + 6 * math.sin(phase * 2 + 1.2), 12, 4, phase * 2 + 2), cape_wave=1.4,
                     cape_width=2.0, hem=(6, 3.5)))

    jump = [
        p(hip=(15.5, 26.5), torso=8.5, feet=((13.5, GROUND), (17.5, 29.5)), hood=((-5, -5), (-8.5, -1)),
          cape_far=(6, 13, 4, 0.5), cape_near=(-4, 12, 4, 2.0), cape_wave=0.3),
        p(hip=(15.5, 25.5), torso=8, feet=((13, 29.5), (18, 28.5)), hood=((-5, -5.5), (-8.5, -1.5)),
          cape_far=(16, 13, 12, 1.5), cape_near=(4, 12, 8, 3.0), cape_wave=0.5),
        p(hip=(15.5, 25.5), torso=8, feet=((13.5, 30), (17.5, 29.5)), hood=((-4.5, -6.5), (-8, -3)),
          cape_far=(44, 12, 30, 2.5), cape_near=(26, 11, 24, 4.0), cape_wave=0.7),
    ]
    fall = [p(hip=(15.5, 26), torso=8, feet=((13.5 - k * 0.5, 30.5), (17.5, 30 - k * 0.5)),
              hood=((-4.5 - k * 0.5, -8 + k * 0.5), (-8 + k * 0.5, -5.5 - k * 0.5)),
              cape_far=(146 - k * 6, 12, -20, k * 2.1), cape_near=(122 + k * 5, 11, -15, 1 + k * 2.1),
              cape_wave=0.9, cape_width=2.0)
            for k in range(3)]
    land = [
        p(**stand(29.5, 12.5, 18.5), torso=6.5, head=(0.5, -3), hood=((-1, -7), (-6, -6.5)),
          cape_far=(120, 12, 40, 0), cape_near=(90, 11, 50, 1.5), cape_wave=0.6, hem=(5.5, 5.5)),
        p(**stand(28.5, 13, 18), torso=7.5, hood=((-3, -7.5), (-7, -5)),
          cape_far=(50, 14, -30, 1), cape_near=(30, 13, -20, 2.5), cape_wave=0.6),
        p(**stand(), hood=((-4.5, -6.5), (-8, -3)), cape_far=(18, 15, 4, 2), cape_near=(6, 14, 0, 3.5)),
    ]

    lunge = stand(27.5, 12.5, 19.5)
    attack_side = [
        p(**lunge, lean=-1.5, hand=(-4, 1), blade=(-135, 6), eyes="fierce", hood=((-3, -7), (-7, -4.5)),
          cape_far=(14, 14, 4, 0), cape_near=(2, 13, 0, 1.5)),
        p(**lunge, lean=2.5, hand=(6, -1), blade=(-45, 6), eyes="fierce",
          hood=swept, cape_far=(70, 13, 10, 1), cape_near=(48, 12, 10, 2.5), cape_wave=0.9),
        p(**lunge, lean=2.5, hand=(6, 1), blade=(0, 6), eyes="fierce",
          hood=swept, cape_far=(84, 13, -6, 2), cape_near=(58, 12, 4, 3.5), cape_wave=0.9),
        p(**lunge, lean=2, hand=(5, 3), blade=(45, 6), eyes="fierce",
          hood=((-5.5, -5.5), (-9, -2)), cape_far=(60, 13, 20, 3), cape_near=(40, 12, 16, 4.5), cape_wave=0.7),
        p(**lunge, lean=1, hand=(4, 4), blade=(90, 5), hood=((-5, -6), (-8.5, -2.5)),
          cape_far=(32, 14, 10, 4), cape_near=(16, 13, 8, 5.5)),
    ]
    attack_up = [
        p(**stand(28.5, 13, 18.5), torso=7.5, lean=-0.5, hand=(3, 4), blade=(45, 5), eyes="fierce",
          cape_far=(30, 14, 10, 0), cape_near=(16, 13, 6, 1.5)),
        p(**stand(26.5, 14, 17.5), torso=8.5, hand=(3, -6), blade=(-45, 6),
          eyes="fierce", hood=((-5, -5), (-8.5, -1.5)), cape_far=(6, 14, 6, 1), cape_near=(-4, 13, 4, 2.5)),
        p(**stand(26.5, 14, 17.5), torso=8.5, hand=(0, -7), blade=(-90, 6),
          eyes="fierce", hood=((-5, -5), (-8.5, -1.5)), cape_far=(10, 14, 4, 2), cape_near=(0, 13, 4, 3.5)),
        p(**stand(27, 14, 17.5), hand=(-3, -5), blade=(-135, 6), eyes="fierce",
          hood=((-4.5, -6), (-8, -2.5)), cape_far=(20, 14, 10, 3), cape_near=(8, 13, 6, 4.5)),
        p(**stand(), hand=(3, 3), blade=(-45, 5), hood=((-4.5, -6.5), (-8, -3)),
          cape_far=(24, 15, 12, 4), cape_near=(12, 14, 6, 5.5)),
    ]
    tucked = {"hip": (15.5, 24.5), "torso": 7.5, "feet": ((13, 28), (18, 27.5))}
    attack_down = [
        p(**tucked, hand=(1, -6), blade=(-90, 6), eyes="fierce", hood=lifted,
          cape_far=(140, 11, -20, 0), cape_near=(118, 10, -10, 1.5), cape_wave=0.8),
        p(**tucked, hand=(1, 6), blade=(90, 6), eyes="fierce",
          hood=((-2, -8.5), (-5.5, -7.5)), cape_far=(155, 12, -20, 1), cape_near=(135, 11, -15, 2.5), cape_wave=0.8),
        p(**tucked, hand=(2, 6), blade=(90, 6), eyes="fierce",
          hood=((-2, -8.5), (-5.5, -7.5)), cape_far=(160, 12, -25, 2), cape_near=(140, 11, -20, 3.5), cape_wave=0.8),
        p(**tucked, hand=(3, 5), blade=(45, 6), eyes="fierce", hood=lifted,
          cape_far=(150, 12, -20, 3), cape_near=(128, 11, -15, 4.5), cape_wave=0.8),
        p(**tucked, hand=(3, 3), blade=(45, 5), hood=lifted,
          cape_far=(136, 11, -15, 4), cape_near=(114, 10, -10, 5.5), cape_wave=0.8),
    ]
    streak = {"hip": (14, 27), "lean": 4.5, "torso": 7, "head": (1.5, -3), "eyes": "fierce",
              "feet": ((8.5, 29.5), (11.5, 30.5)), "hood": ((-8, -3.5), (-10.5, -0.5)), "cape_width": 1.5,
              "hem": (6.5, 2.5)}
    dash = [
        p(**streak, cape_far=(96, 13, -4, 0), cape_near=(80, 12, 4, 1.5), cape_wave=0.6, trail=1),
        p(**streak, cape_far=(94, 13, -6, 1.5), cape_near=(78, 12, 6, 3), cape_wave=0.7, trail=2),
        p(**streak, cape_far=(92, 13, -4, 3), cape_near=(80, 12, 4, 4.5), cape_wave=0.7, trail=3),
        p(**stand(28, 17, 13.5), lean=-1, hood=((-2.5, -7.5), (-6.5, -5.5)),
          cape_far=(70, 13, 50, 4), cape_near=(50, 12, 40, 5.5), cape_wave=0.6),
    ]
    hurt = [
        p(**stand(27.5, 12.5, 17), lean=-2.5, head=(-0.5, -3.5), eyes="wide", hand=(-4, -3),
          hood=((-1.5, -7.5), (-5.5, -7)), cape_far=(-20, 12, -10, 0), cape_near=(-30, 11, -10, 1.5),
          cape_wave=0.8),
        p(**stand(27.5, 13, 17), lean=-1.5, eyes="wide", hood=((-2.5, -7.5), (-6.5, -6)),
          cape_far=(-6, 13, 0, 1), cape_near=(-16, 12, 0, 2.5)),
        p(**stand(), lean=-0.5, hood=((-4, -7), (-7.5, -4)), cape_far=(14, 14, 8, 2), cape_near=(2, 13, 4, 3.5)),
    ]
    heal = []
    for i in range(6):
        breath = math.sin(i / 6 * math.tau)
        motes = [(x, 30 - (offset + i * 3) % 18) for x, offset in ((8, 0), (24, 9), (11, 5), (21, 14))]
        heal.append(p(**stand(29, 12, 18.5), torso=7 + 0.5 * breath, head=(1, -3), eyes="closed",
                      hood=((-5.5, -5 + 0.5 * breath), (-8, -1.5)), cape_far=(-4 + 3 * breath, 13, 10, i * 1.05),
                      cape_near=(-14 + 3 * breath, 12, 10, 1.5 + i * 1.05), cape_width=3.0, motes=motes))
    steal = [
        p(**stand(27.5, 13, 18.5), lean=2, hand=(7, 0), eyes="wide", motes=((28, 17), (26, 20), (29, 21)),
          hood=((-5, -6), (-8.5, -2.5)), cape_far=(30, 14, 10, 0), cape_near=(16, 13, 6, 1.5)),
        p(**stand(27.5, 13, 18.5), lean=1.5, hand=(6, 1), eyes="wide", motes=((24, 18), (22, 20), (25, 21)),
          hood=((-5, -6), (-8.5, -2.5)), cape_far=(24, 14, 10, 1), cape_near=(10, 13, 6, 2.5)),
        p(**stand(27.5, 13, 18.5), lean=-0.5, hand=(2, 2), eyes="open", motes=((20, 19), (19, 21)),
          cape_far=(10, 14, 6, 2), cape_near=(-4, 13, 4, 3.5)),
        p(**stand(), hand=(1, 3), eyes="wide", motes=((7, 14), (24, 13), (9, 23), (25, 22)), hood=lifted,
          cape_far=(50, 13, 10, 3), cape_near=(28, 12, 10, 4.5), cape_width=3.0),
    ]
    ring = [(16 + math.cos(a) * 12, 20 + math.sin(a) * 10) for a in (i / 8 * math.tau + 0.3 for i in range(8))]
    shadow_power = [
        p(**stand(29, 12.5, 18.5), torso=7, hand=(1, 3), far_hand=(2, 3), eyes="closed",
          hood=((-5.5, -5), (-8, -1.5)), cape_far=(-6, 13, 4, 0), cape_near=(-16, 12, 4, 1.5), cape_width=3.0),
        p(**stand(26.5, 12, 19), torso=8.5, hand=(6, -4), far_hand=(-6, -4), eyes="wide", hood=lifted,
          cape_far=(115, 12, 10, 1), cape_near=(70, 11, 10, 2.5), cape_width=3.0, motes=ring[::2]),
        p(**stand(27, 12.5, 18.5), torso=8.5, hand=(5, -2), far_hand=(-5, -2), eyes="wide", hood=lifted,
          cape_far=(95, 12, 20, 2), cape_near=(60, 11, 20, 3.5), cape_width=3.0, motes=ring[1::2]),
        p(**stand(), hand=(2, 4), hood=((-4, -7), (-7.5, -4)), cape_far=(45, 13, 20, 3),
          cape_near=(25, 12, 15, 4.5)),
    ]
    death = [
        hurt[0],
        p(**stand(28, 12, 17), lean=-2, eyes="wide", hood=((-2, -7.5), (-6, -6.5)),
          cape_far=(-10, 13, 0, 1), cape_near=(-20, 12, 0, 2.5)),
        p(**stand(29.5, 12.5, 18), torso=7, lean=0.5, head=(1.5, -3), hood=((-4, -6), (-7.5, -2.5)),
          cape_far=(20, 13, 20, 2), cape_near=(6, 12, 20, 3.5)),
        p(**stand(30, 12, 18.5), torso=6, lean=3, head=(2.5, -2.5), eyes="closed", hood=((-5, -5), (-8, -1)),
          cape_far=(60, 12, 60, 3), cape_near=(40, 11, 60, 4.5)),
        p(hip=(13, 30), torso=5, lean=7, head=(3, -1.5), eyes="none", feet=((8, GROUND), (10, GROUND)),
          hood=((-5, -3), (-8, 0)), cape_far=(80, 11, 30, 4), cape_near=(70, 10, 30, 5.5)),
        "dissolve:0.3",
        "dissolve:0.6",
        "dissolve:0.9",
    ]
    return [idle, run, jump, fall, land, attack_side, attack_up, attack_down, dash, hurt, heal, steal,
            shadow_power, death]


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


def _leg(figure: Figure, hip: tuple, foot: tuple, knee: float, label: int) -> None:
    fx, fy = hip[0] + foot[0], hip[1] + foot[1]
    mid = ((hip[0] + fx) / 2 + knee, (hip[1] + fy) / 2)
    figure.limb([hip, mid, (fx, fy - 0.5)], 2, label)
    figure.pixel(fx + 1.5, fy, label)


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
