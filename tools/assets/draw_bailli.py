#!/usr/bin/env python3
"""Draws the Bailli's strips (our own pixel art, no third-party source): the headless magistrate
in his black robe lined with red, an ermine collar, the gold chain of his office, the stump of
his neck still glowing, the sceptre of justice in one hand and an iron ball on a chain in the
other. Strips face left, feet on the bottom row; one frame is FRAME wide.

    python3 tools/assets/draw_bailli.py   # writes godot/assets/bailli/*.png
"""
import math
import os

from PIL import Image, ImageDraw

FRAME = (112, 96)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "bailli")

OUTLINE = (8, 7, 11, 255)
ROBE = (28, 20, 36, 255)
ROBE_LIGHT = (52, 38, 64, 255)
LINING = (122, 30, 36, 255)
ERMINE = (232, 228, 220, 255)
ERMINE_SPOT = (20, 18, 22, 255)
GOLD = (212, 168, 67, 255)
GOLD_DARK = (120, 86, 30, 255)
STUMP = (90, 16, 16, 255)
EMBER = (255, 154, 64, 255)
EMBER_HOT = (255, 232, 160, 255)
SKIN = (170, 150, 140, 255)
IRON = (44, 44, 52, 255)
IRON_LIGHT = (106, 106, 120, 255)
CHAIN = (138, 143, 156, 255)
STAFF = (96, 66, 40, 255)
GRAVITY = (138, 92, 255, 255)
GRAVITY_HOT = (220, 200, 255, 255)

SHOULDER_BACK = (66, 44)
SHOULDER_FRONT = (48, 44)


def chain(draw, a, b):
    steps = max(1, int(math.dist(a, b) / 2))
    for i in range(steps + 1):
        x = round(a[0] + (b[0] - a[0]) * i / steps)
        y = round(a[1] + (b[1] - a[1]) * i / steps)
        draw.point((x, y), fill=CHAIN if i % 2 == 0 else OUTLINE)


def ball(draw, c):
    x, y = c
    draw.ellipse((x - 9, y - 9, x + 9, y + 9), fill=OUTLINE)
    draw.ellipse((x - 8, y - 8, x + 8, y + 8), fill=IRON)
    draw.ellipse((x - 6, y - 6, x - 1, y - 2), fill=IRON_LIGHT)
    for rx, ry in ((4, 3), (-2, 5)):
        draw.point((x + rx, y + ry), fill=IRON_LIGHT)


def arm(draw, shoulder, hand):
    draw.line((shoulder, hand), fill=OUTLINE, width=6)
    draw.line((shoulder, hand), fill=ROBE_LIGHT, width=4)
    draw.ellipse((hand[0] - 2, hand[1] - 2, hand[0] + 2, hand[1] + 2), fill=SKIN, outline=OUTLINE)


def sceptre(draw, hand, angle, glow):
    tip = (hand[0] + math.cos(angle) * 20, hand[1] + math.sin(angle) * 20)
    tail = (hand[0] - math.cos(angle) * 5, hand[1] - math.sin(angle) * 5)
    draw.line((tail, tip), fill=OUTLINE, width=3)
    draw.line((tail, tip), fill=STAFF, width=1)
    if glow > 0:
        draw.ellipse((tip[0] - glow - 2, tip[1] - glow - 2, tip[0] + glow + 2, tip[1] + glow + 2), fill=GRAVITY)
        draw.ellipse((tip[0] - glow, tip[1] - glow, tip[0] + glow, tip[1] + glow), fill=GRAVITY_HOT)
    else:
        draw.ellipse((tip[0] - 3, tip[1] - 3, tip[0] + 3, tip[1] + 3), fill=OUTLINE)
        draw.ellipse((tip[0] - 2, tip[1] - 2, tip[0] + 2, tip[1] + 2), fill=GOLD)


def body(draw, bob, sway, ember):
    top = 40 + bob
    hem = [(38 + sway, 95), (44 + sway, 93), (50, 95), (57 - sway, 93), (64, 95), (70 - sway, 93), (76 - sway, 95)]
    robe = [(46, top), (66, top)] + list(reversed(hem))
    draw.polygon(robe, fill=ROBE, outline=OUTLINE)
    draw.polygon([(47, top + 2), (51, top + 2), (44 + sway, 92), (40 + sway, 93)], fill=ROBE_LIGHT)
    draw.polygon([(51, top + 10), (55, top + 10), (52, 93), (47, 93)], fill=LINING)
    # The ermine collar, spotted, round his shoulders.
    draw.ellipse((42, top - 5, 70, top + 6), fill=ERMINE, outline=OUTLINE)
    for sx in (46, 52, 58, 64):
        draw.point((sx, top), fill=ERMINE_SPOT)
        draw.point((sx + 2, top + 3), fill=ERMINE_SPOT)
    # The gold chain of his office.
    for i in range(13):
        t = i / 12
        x = 47 + t * 18
        y = top + 4 + math.sin(t * math.pi) * 12
        draw.point((round(x), round(y)), fill=GOLD if i % 2 else GOLD_DARK)
    draw.rectangle((54, top + 15, 58, top + 19), fill=GOLD, outline=OUTLINE)
    # No head: the stump of the neck, still glowing.
    draw.ellipse((50, top - 9, 62, top - 2), fill=STUMP, outline=OUTLINE)
    draw.ellipse((53, top - 8, 59, top - 4), fill=EMBER if ember else EMBER_HOT)
    draw.point((56 + (1 if ember else -1), top - 11), fill=EMBER)


def frame(bob=0, sway=0, ember=True, front_hand=(40, 64), sceptre_angle=-1.9, glow=0, back_hand=(72, 72), ball_at=(86, 86)):
    image = Image.new("RGBA", FRAME, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    behind = ball_at[1] < 60  # overhead, the ball and its chain pass behind him
    if behind:
        chain(draw, back_hand, ball_at)
        ball(draw, ball_at)
    arm(draw, (SHOULDER_BACK[0], SHOULDER_BACK[1] + bob), back_hand)
    body(draw, bob, sway, ember)
    if not behind:
        chain(draw, back_hand, ball_at)
        ball(draw, ball_at)
    arm(draw, (SHOULDER_FRONT[0], SHOULDER_FRONT[1] + bob), front_hand)
    sceptre(draw, front_hand, sceptre_angle, glow)
    return image


def strip(name, frames):
    sheet = Image.new("RGBA", (FRAME[0] * len(frames), FRAME[1]), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * FRAME[0], 0))
    sheet.save(os.path.join(OUT, name + ".png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    strip("idle", [frame(sway=s, ember=e, bob=b) for s, e, b in ((0, True, 0), (1, False, 0), (0, True, 1), (-1, False, 1))])
    strip("walk", [frame(bob=b, sway=s, ember=i % 2 == 0, ball_at=(84 + d, 86), front_hand=(40 + h, 64)) for i, (b, s, d, h) in enumerate(((0, 1, 0, 0), (1, 2, 1, -1), (1, 1, 2, -2), (0, -1, 2, -1), (1, -2, 1, 0), (1, -1, 0, 1)))])
    # The ball goes round over his head and comes down in front of him.
    swing = [((76, 60), (92, 78)), ((74, 50), (98, 54)), ((70, 40), (86, 22)), ((64, 34), (58, 10)), ((58, 34), (30, 18)), ((52, 40), (14, 44)), ((48, 50), (16, 76)), ((46, 56), (20, 86))]
    strip("swing", [frame(back_hand=h, ball_at=b, ember=i % 2 == 0, front_hand=(42, 60)) for i, (h, b) in enumerate(swing)])
    strip("cast", [frame(front_hand=(38, 50 - i * 3), sceptre_angle=-1.75, glow=g, ember=i % 2 == 0) for i, g in enumerate((0, 1, 2, 3, 4, 3))])


if __name__ == "__main__":
    main()
