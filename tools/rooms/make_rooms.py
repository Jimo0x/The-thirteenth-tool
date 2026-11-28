"""Builds the long rooms that stretch each zone before its boss, and splices them into the chain.

Each room is laid out from a seed: a ground line that climbs, drops and breaks over spiked pits,
one-way planks above it and a higher route over those, an open stretch where the zone's champion
waits, a Cierge near the start. Then the neighbours' exits are pointed at the new room.

    python3 -I tools/rooms/make_rooms.py      # writes godot/scenes/rooms/<name>.tscn, rewires exits
    python3 -I tools/rooms/reach.py godot/scenes/rooms   # then check she can cross them
"""
import random
import re
from pathlib import Path

ROOMS = Path(__file__).resolve().parents[2] / "godot" / "scenes" / "rooms"
TILE = 16

# Spliced between `after` and `before` (whose exits toward each other are pointed at it).
# `rtl`: entered from the right, left by the left (the nef climbs westward).
SPECS = [
    dict(name="douves_04", after="douves_02", before="douves_03", width=110, height=26, seed=4, music="cemetery", biome="cemetery", foes="zzhzhz", champion="1", item=True),
    dict(name="douves_05", after="douves_04", before="douves_03", width=96, height=24, seed=15, music="cemetery", biome="cemetery", foes="hzhgz", champion="7"),
    dict(name="marais_03", after="marais_01", before="marais_02", width=104, height=26, seed=7, music="swamp", biome="swamp", foes="iigigi", champion="2", item=True),
    dict(name="catacombes_02", after="catacombes", before="crypte_03", width=100, height=26, seed=11, music="catacombs", biome=None, foes="jzsjzg", champion="3"),
    dict(name="ville_05", after="ville_03", before="ville_04", width=112, height=24, seed=5, music="town", biome="town", foes="wwgwsw", champion="4", item=True, town=True),
    dict(name="chateau_04", after="chateau_02", before="chateau_03", width=110, height=28, seed=9, music="hall", biome="hall", foes="sgjsgz", champion="5", item=True),
    dict(name="nef_04", after="nef_01", before="nef_02", width=100, height=28, seed=21, music="church", biome="church", foes="jgMjgs", champion="6", rtl=True),
]


def build(spec):
    rng = random.Random(spec["seed"])
    w, h = spec["width"], spec["height"]
    grid = [["." for _ in range(w)] for _ in range(h)]
    base = h - 4
    lowest, highest = h - 4, h - 11
    ground = [base] * w
    pits = set()
    x = 8
    arena = (int(w * 0.6), int(w * 0.6) + 22)
    while x < w - 10:
        length = rng.randint(6, 12)
        if arena[0] - 2 <= x <= arena[1]:
            x = arena[1] + 1
            continue
        kind = rng.choice(["flat", "step", "step", "pit", "pit"])
        level = ground[x - 1]
        if kind == "step":
            level = max(highest, min(lowest, level + rng.choice([-3, -2, 2, 3])))
        for i in range(x, min(x + length, w)):
            ground[i] = level
        if kind == "pit" and level + 2 <= h - 2:
            width = rng.randint(3, 5)
            for i in range(x + 2, min(x + 2 + width, w - 10)):
                pits.add(i)
        x += length
    for i in range(arena[0], arena[1]):
        ground[i] = ground[arena[0] - 1]
    for i in range(w - 8, w):
        ground[i] = ground[w - 9]

    for i in range(w):
        for y in range(ground[i], h):
            grid[y][i] = "#"
        if i in pits:
            for y in range(ground[i], ground[i] + 2):
                grid[y][i] = "."
            grid[ground[i] + 2][i] = "^"
    for i in range(w):
        grid[0][i] = "#"
    for y in range(h):
        grid[y][0] = grid[y][w - 1] = "#"
    for side in (0, w - 1):
        g = ground[side]
        for y in range(g - 3, g):
            grid[y][side] = "."

    # Planks over the pits and along the way, and a higher route over those.
    upper = []
    i = 6
    while i < w - 8:
        span = rng.randint(3, 6)
        top = min(ground[i:i + span]) - rng.choice([4, 5])
        if not (arena[0] - 3 <= i <= arena[1] + 1) and top > 3:
            for k in range(i, i + span):
                grid[top][k] = "-"
            if rng.random() < 0.5 and top - 4 > 3:
                hi = top - 4
                start = i + rng.randint(-2, 2)
                for k in range(max(2, start), min(w - 3, start + span + 1)):
                    grid[hi][k] = "-"
                upper.append((max(2, start), hi))
        i += span + rng.randint(5, 9)

    def stand(cx):
        return ground[cx] - 1

    def free(cx, cy):
        return 0 < cx < w - 1 and 0 < cy < h and grid[cy][cx] == "."

    def put(glyph, cx, cy):
        if free(cx, cy):
            grid[cy][cx] = glyph
            return True
        return False

    put("v", 6, stand(6))
    put(spec["champion"], (arena[0] + arena[1]) // 2, stand((arena[0] + arena[1]) // 2))
    flats = [c for c in range(14, w - 10) if c not in pits and not (arena[0] - 4 <= c <= arena[1] + 4) and ground[c - 1] == ground[c] == ground[c + 1]]
    rng.shuffle(flats)
    for glyph, cx in zip(spec["foes"], flats):
        put(glyph, cx, stand(cx))
    high = sorted(upper, key=lambda p: -p[0])
    if spec.get("item") and high:
        put("&", high[0][0] + 1, high[0][1] - 1)
    if len(high) > 1:
        put("x", high[-1][0] + 1, high[-1][1] - 1)
    for cx in range(10, w - 6, 13):
        put("*", cx, max(2, stand(cx) - 5))
    if spec.get("town"):
        for cx in range(3, w - 4, 9):
            if cx not in pits and ground[cx] == ground[cx + 1]:
                put("H" if cx % 2 else "L", cx, stand(cx))

    _close_low_gaps(grid)
    if spec.get("rtl"):
        grid = [list(reversed(row)) for row in grid]
        ground = list(reversed(ground))
    return grid, ground


def _close_low_gaps(grid):
    """Ysolde stands 3 tiles tall: a space exactly 2 tiles high over a floor gets a plank removed
    (or its ceiling cut) until none is left."""
    h, w = len(grid), len(grid[0])
    changed = True
    while changed:
        changed = False
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if grid[y][x] == "#" or grid[y + 1][x] not in "#-":
                    continue
                top = y
                while top >= 0 and grid[top][x] != "#":
                    top -= 1
                if top >= 0 and y - top == 2:
                    if grid[y + 1][x] == "-":
                        grid[y + 1][x] = "."
                    else:
                        grid[top][x] = "."
                    changed = True


def write(spec, grid, ground):
    w, h = spec["width"], spec["height"]
    rtl = spec.get("rtl", False)
    entry_x, out_x = (w - 1, 0) if rtl else (0, w - 1)
    entry_row, out_row = ground[entry_x] - 1, ground[out_x] - 1
    edge = lambda cx: 8 if cx == 0 else w * TILE - 8
    inner = lambda cx: 24 if cx == 0 else w * TILE - 40
    layout = "\n".join("".join(row) for row in grid)
    biome = f'biome = &"{spec["biome"]}"\n' if spec["biome"] else ""
    text = f'''[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="res://scripts/world/room.gd" id="room"]
[ext_resource type="Script" path="res://scripts/world/room_exit.gd" id="exit"]

[sub_resource type="RectangleShape2D" id="shape_ExitBack"]
size = Vector2(16, 32)

[sub_resource type="RectangleShape2D" id="shape_ExitForward"]
size = Vector2(16, 32)

[node name="{spec["name"]}" type="Node2D"]
script = ExtResource("room")
music = &"{spec["music"]}"
layout = "{layout}"
room_id = &"{spec["name"]}"
{biome}
[node name="start" type="Marker2D" parent="." groups=["spawn"]]
position = Vector2({inner(entry_x)}, {entry_row * TILE})

[node name="from_next" type="Marker2D" parent="." groups=["spawn"]]
position = Vector2({inner(out_x)}, {out_row * TILE})

[node name="ExitBack" type="Area2D" parent="."]
position = Vector2({edge(entry_x)}, {entry_row * TILE})
collision_layer = 0
collision_mask = 2
script = ExtResource("exit")
target_room = "res://scenes/rooms/{spec["after"]}.tscn"
target_spawn = &"from_next"

[node name="Shape" type="CollisionShape2D" parent="ExitBack"]
shape = SubResource("shape_ExitBack")

[node name="ExitForward" type="Area2D" parent="."]
position = Vector2({edge(out_x)}, {out_row * TILE})
collision_layer = 0
collision_mask = 2
script = ExtResource("exit")
target_room = "res://scenes/rooms/{spec["before"]}.tscn"
target_spawn = &"start"

[node name="Shape" type="CollisionShape2D" parent="ExitForward"]
shape = SubResource("shape_ExitForward")
'''
    (ROOMS / f'{spec["name"]}.tscn').write_text(text)


def rewire(spec):
    """`after` leaves into this room's start; `before` comes back into its from_next."""
    after = ROOMS / f'{spec["after"]}.tscn'
    text = after.read_text()
    text = text.replace(f'target_room = "res://scenes/rooms/{spec["before"]}.tscn"\ntarget_spawn = &"start"',
                        f'target_room = "res://scenes/rooms/{spec["name"]}.tscn"\ntarget_spawn = &"start"')
    after.write_text(text)
    before = ROOMS / f'{spec["before"]}.tscn'
    text = before.read_text()
    text = re.sub(rf'target_room = "res://scenes/rooms/{spec["after"]}\.tscn"\ntarget_spawn = &"(\w+)"',
                  f'target_room = "res://scenes/rooms/{spec["name"]}.tscn"\ntarget_spawn = &"from_next"', text)
    before.write_text(text)


if __name__ == "__main__":
    for spec in SPECS:
        grid, ground = build(spec)
        write(spec, grid, ground)
        rewire(spec)
        print(spec["name"], f'{spec["width"]}x{spec["height"]}')
