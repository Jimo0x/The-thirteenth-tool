"""Shadow-puppet primitives: shapes are drawn as labels on a grid, then cleaned,
rim-lit on the edges facing the light and coloured from a palette."""

import math

from PIL import Image, ImageDraw

EMPTY, FAR, NEAR, EYE, FLAME, CORE, SMEAR = range(7)
SOLID = (FAR, NEAR)
# Light comes from the front-top of a right-facing figure; flip_h mirrors it in game.
LIGHT = (math.cos(math.radians(-50)), math.sin(math.radians(-50)))


class Figure:
    def __init__(self, width: int, height: int, tiling: bool = False):
        """A tiling figure wraps at its borders, so seams get no rim."""
        self.width = width
        self.height = height
        self.tiling = tiling
        self.labels = Image.new("L", (width, height), EMPTY)
        self._draw = ImageDraw.Draw(self.labels)

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, label: int) -> None:
        self._draw.ellipse((_px(cx - rx), _px(cy - ry), _px(cx + rx), _px(cy + ry)), fill=label)

    def polygon(self, points, label: int) -> None:
        self._draw.polygon([(_px(x), _px(y)) for x, y in points], fill=label)

    def pixel(self, x: float, y: float, label: int) -> None:
        x, y = _px(x), _px(y)
        if 0 <= x < self.width and 0 <= y < self.height:
            self.labels.putpixel((x, y), label)

    def limb(self, points, width: int, label: int) -> None:
        """A polyline of square pen stamps, so a 2 px limb stays exactly 2 px thick."""
        offset = (width - 1) / 2
        last = None
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            steps = max(1, math.ceil(max(abs(x1 - x0), abs(y1 - y0)) * 2))
            for i in range(steps + 1):
                x = _px(x0 + (x1 - x0) * i / steps - offset)
                y = _px(y0 + (y1 - y0) * i / steps - offset)
                # Fill the elbow of a diagonal step so the line stays 4-connected and survives clean().
                stamps = [(x, y)] if last is None or last[0] == x or last[1] == y else [(x, last[1]), (x, y)]
                for sx, sy in stamps:
                    self._draw.rectangle((sx, sy, sx + width - 1, sy + width - 1), fill=label)
                last = (x, y)

    def arc(self, cx: float, cy: float, radius: float, start: float, end: float, label: int, thickness: int = 1) -> None:
        """A crescent: inner rings span less, so the stroke is thick in the middle and thin at
        the ends. Angles in degrees, 0 = right, 90 = down (screen space)."""
        for r in range(thickness):
            trim = (end - start) * 0.18 * r
            a0, a1 = start + trim, end - trim
            steps = max(2, math.ceil(abs(a1 - a0) / 180 * math.pi * (radius - r) * 2))
            for i in range(steps + 1):
                a = math.radians(a0 + (a1 - a0) * i / steps)
                self.pixel(cx + math.cos(a) * (radius - r), cy + math.sin(a) * (radius - r), label)

    def clean(self) -> None:
        """Fills pinholes and drops pixels with no neighbour at all."""
        px = self.labels.load()
        for _ in range(2):
            for y in range(self.height):
                for x in range(self.width):
                    if px[x, y] == EMPTY:
                        around = [self._at(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
                        solid = [a for a in around if a in SOLID]
                        if len(solid) >= 3:
                            px[x, y] = max(set(solid), key=solid.count)
                    elif px[x, y] in SOLID and not any(self._at(x + dx, y + dy) in SOLID
                                                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        px[x, y] = EMPTY  # touches the body only by a corner: reads as a stray speck

    def render(self, palette: dict) -> Image.Image:
        self.clean()
        colours = {label: _rgba(palette[key]) for label, key in (
            (FAR, "silhouette_far"), (NEAR, "silhouette"), (EYE, "eye"),
            (FLAME, "flame"), (CORE, "flame_core"), (SMEAR, "eye"))}
        bright, dim = _rgba(palette["rim"]), _rgba(palette["rim_far"])
        image = Image.new("RGBA", (self.width, self.height), (0, 0, 0, 0))
        out = image.load()
        for y in range(self.height):
            for x in range(self.width):
                label = self._at(x, y)
                if label == EMPTY:
                    continue
                out[x, y] = colours[label]
                if label not in SOLID:
                    continue
                facing = self._facing_light(x, y)
                if facing > 0.75 and label == NEAR:
                    out[x, y] = bright
                elif facing > 0.35:
                    out[x, y] = dim
        return image

    def _facing_light(self, x: int, y: int) -> float:
        """Cosine between the edge normal (toward the empty neighbours) and the light."""
        if all(self._at(x + dx, y + dy) != EMPTY for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            return 0.0  # an inner corner: lighting it would thicken the rim to 2 px
        nx = ny = 0.0
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            if self._at(x + dx, y + dy) == EMPTY:
                weight = 1.0 if dx == 0 or dy == 0 else 0.5
                nx += dx * weight
                ny += dy * weight
        length = math.hypot(nx, ny)
        if length == 0:
            return 0.0
        return (nx * LIGHT[0] + ny * LIGHT[1]) / length

    def _at(self, x: int, y: int) -> int:
        if self.tiling:
            return self.labels.getpixel((x % self.width, y % self.height))
        if 0 <= x < self.width and 0 <= y < self.height:
            return self.labels.getpixel((x, y))
        return EMPTY


def _px(value: float) -> int:
    """Rounds halves up; Python's round() sends 2.5 and 3.5 the same way and makes limbs jitter."""
    return math.floor(value + 0.5)


def _rgba(hex_colour: str) -> tuple:
    return tuple(int(hex_colour[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def rotate(dx: float, dy: float, degrees: float) -> tuple:
    a = math.radians(degrees)
    return dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)
