"""Can Ysolde cross every room? From each spawn, lists the exits she cannot reach.

Grid model, 16 px tiles: standing she fills 3 cells (40 px), rolling 1; a jump (double jump
included) rises up to RISE tiles and drifts up to AIR tiles sideways at the top; she falls
straight down and drops through planks. False walls (W) count as open, spikes as walkable, and
the Lacot hauls her to any ring (o) within REACH tiles of a jump.

    python3 -I tools/rooms/reach.py godot/scenes/rooms               # every room, exit code 1 on a block
    python3 -I tools/rooms/reach.py godot/scenes/rooms --no-grapple  # before the Lacot is found
    python3 -I tools/rooms/reach.py godot/scenes/rooms --single-jump # before the Ailes de cire
    python3 -I tools/rooms/reach.py godot/scenes/rooms/ville_03.tscn from_next  # draws what she reaches (+)
"""
import re
import sys
from collections import deque
from pathlib import Path

TILE = 16
SINGLE = "--single-jump" in sys.argv
RISE = 4 if SINGLE else 6
AIR = 5 if SINGLE else 8
REACH = 6
GRAPPLE = "--no-grapple" not in sys.argv


def parse(path):
    text = path.read_text()
    rows = re.search(r'layout = "(.*?)"\n', text, re.S).group(1).split("\n")
    shapes = {m.group(1): tuple(map(float, m.group(2, 3))) for m in re.finditer(r'\[sub_resource type="RectangleShape2D" id="([^"]+)"\]\nsize = Vector2\(([-\d.]+), ([-\d.]+)\)', text)}
    spawns = {m.group(1): tuple(map(float, m.group(2, 3))) for m in re.finditer(r'\[node name="([^"]+)" type="Marker2D"[^\n]*\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)', text)}
    exits = {}
    for m in re.finditer(r'\[node name="([^"]+)" type="Area2D" parent="\."\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)(.*?)(?=\n\[node name="[^"]+" type="(?:Area2D|Marker2D|Node2D)"|\Z)', text, re.S):
        if 'target_room' not in m.group(4):
            continue
        shape = re.search(r'shape = SubResource\("([^"]+)"\)', m.group(4))
        exits[m.group(1)] = (float(m.group(2)), float(m.group(3)), shapes[shape.group(1)])
    return rows, spawns, exits


def reach(rows, start):
    H, W = len(rows), len(rows[0])

    def solid(x, y):
        if not (0 <= x < W and 0 <= y < H):
            return True  # outside the room is stone, as in RoomLayout
        return rows[y][x] == "#"

    def floor(x, y):
        return solid(x, y + 1) or (0 <= y + 1 < H and 0 <= x < W and rows[y + 1][x] in "-%")

    def free(x, y, h=3):
        return all(not solid(x, y - k) for k in range(h))

    def land(x, y):
        """Fall from (x, y) to the cell where the feet come to rest, or None off the map."""
        while not floor(x, y):
            y += 1
            if y >= H or solid(x, y):
                return None
        return (x, y)

    rings = [(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c == "o"] if GRAPPLE else []
    seen, todo, risen = set(), deque(), set()
    first = land(*start)
    if first is None:
        return seen, risen
    seen.add(first)
    todo.append(first)
    while todo:
        x, y = todo.popleft()
        nexts = []
        for dx in (-1, 1):
            nx = x + dx
            if 0 <= nx < W and (free(nx, y) or (free(nx, y, 1) and free(x, y, 1))):
                spot = land(nx, y)
                if spot:
                    nexts.append(spot)
        if 0 <= y + 1 < H and rows[y + 1][x] in "-%":  # drop through a plank
            spot = land(x, y + 1)
            if spot:
                nexts.append(spot)
        for rise in range(1, RISE + 1):
            if not free(x, y - rise):
                break
            top = y - rise
            risen.add((x, top))  # an exit in the ceiling is taken on the way up
            if floor(x, top) and free(x, top):
                nexts.append((x, top))
            for dx in (-1, 1):
                for step in range(1, AIR + 1):
                    nx = x + dx * step
                    if not (0 <= nx < W) or not free(nx, top):
                        break
                    spot = land(nx, top)
                    if spot:
                        nexts.append(spot)
        for rx, ry in rings:  # Lacot: from the top of a jump, hauled to a ring within reach
            if abs(rx - x) <= REACH and 0 <= (y - 1) - ry <= REACH + RISE and free(rx, ry + 2):
                nexts.append((rx, ry + 2))
        for spot in nexts:
            if spot not in seen:
                seen.add(spot)
                todo.append(spot)
    return seen, risen


def touches(cells, exit_):
    ex, ey, (w, h) = exit_
    for x, y in cells:
        body = (x * TILE + 2, (y + 1) * TILE - 40, x * TILE + 14, (y + 1) * TILE)
        if body[0] < ex + w / 2 and body[2] > ex - w / 2 and body[1] < ey + h / 2 and body[3] > ey - h / 2:
            return True
    return False


def show(path, spawn):
    rows, spawns, _ = parse(path)
    sx, sy = spawns[spawn]
    cells, _ = reach(rows, (int(sx // TILE), int(sy // TILE)))
    for y, row in enumerate(rows):
        print("%2d|%s" % (y, "".join("+" if (x, y) in cells else c for x, c in enumerate(row))))


def check(rooms):
    blocked = 0
    for path in sorted(rooms.glob("*.tscn")):
        rows, spawns, exits = parse(path)
        for name, (sx, sy) in spawns.items():
            cells, risen = reach(rows, (int(sx // TILE), int(sy // TILE)))
            missing = [e for e, data in exits.items() if not touches(cells | risen, data)]
            if missing:
                blocked += 1
                print(f"{path.stem}: from '{name}' cannot reach {missing}")
    print(f"{blocked} blocked spawn(s)")
    return blocked


target = Path(sys.argv[1])
if target.is_file():
    show(target, sys.argv[2])
else:
    sys.exit(1 if check(target) else 0)
