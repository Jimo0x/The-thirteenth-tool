# Gothicvania assets

CC0 pixel art by Ansimuz, fetched by `tools/assets/fetch.sh` (list: `tools/assets/manifest.tsv`,
licences: `CREDITS.md`). To replace a strip with new art, keep its file name and update its
row in the animation table of the script that uses it; nothing else refers to the files.

Strips are one animation each, frames side by side, all frames the same width. In each table:
`count` = frames in the strip, `first`/`take` = the part played, `align`:

- `feet` (default): the strip draws the feet on its bottom row, centred in the frame.
- `center`: the character moves inside its frames (jumps, flips); each frame's visible
  content is centred on the body.

| Strip | Frames | Used by |
|---|---|---|
| `hero/idle.png` | 4 | `Player.ANIMS` idle |
| `hero/run.png` | 12 | run |
| `hero/jump.png` | 5 | jump (0–2), roll (2–3), fall (4) |
| `hero/crouch.png` | 3 | crouch, land (0–1) |
| `hero/attack.png` | 6 | combo hits 1 and 2 |
| `hero/jump-attack.png` | 6 | combo finisher, air attack, pogo |
| `hero/crouch-slash.png` | 4 | crouching attack |
| `hero/hurt.png` | 3 | hurt, death |
| `hero/jump-climb.png` | 7 | ledge climb (not used yet) |
| `hound/*.png` | 6 / 12 / 5 / 6 | `Hound.ANIMS` |
| `castle/tileset.png` | 16 px grid | `Room.CASTLE` (tops, fills, caps, planks) |
| `castle/background.png` | 960×304 | `Room.CASTLE.backdrop` |
| `fx/spark.png` | 7 × 32 px | enemy death burst |
| `ghost/`, `fire_skull/`, `fx/dark_bolt.png` | | next Redites (R2) |
