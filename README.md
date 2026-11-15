# Umbral Hollow

A 2D action-platformer (metroidvania) in the spirit of *Hollow Knight* and
*Blasphemous* — tight, nervous movement and a telegraphed, multi-phase boss
fight — built on a **dependency-free HTML5 Canvas engine** and packaged for
**Windows and Linux** with Electron.

> This is a **playable vertical slice**, not a finished game: one hand-built
> zone ("The Sunken Reliquary"), two enemy types, and one three-phase boss
> ("The Hollow Warden"). It's a solid, well-tested foundation designed to be
> extended into a full game — see [Extending it](#extending-it).

All art is drawn procedurally with canvas primitives; **no third-party or
copyrighted assets** are included.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | ← → / A D | D-pad / left stick |
| Jump (variable height) | Z / Space | A |
| Attack | X / J | X |
| Dash (i-frames) | C / K | B / RB |
| Heal (hold, costs soul) | hold ↓ | hold down |
| Pause | Esc | Start |
| Wall-jump | jump while sliding a wall | — |

## Game feel

The platforming is tuned for responsiveness, with the techniques good action
games rely on:

- **Coyote time** — you can still jump for a few frames after leaving a ledge.
- **Jump buffering** — a jump pressed just before landing still fires.
- **Variable jump height** — release early to hop, hold to leap.
- **Dash with i-frames** — a short invulnerable burst on a cooldown.
- **Wall slide & wall-jump**, **knockback**, **hit-stop**, and **screen-shake**
  for weighty impacts.

Combat mirrors the *Hollow Knight* loop: hitting enemies builds **soul**, which
you spend to **heal** (hold down while grounded) — risk/reward under pressure.

## The boss

**The Hollow Warden** fights in three phases that escalate as its health drops.
Every attack has a readable **windup (telegraph) → active → recovery** rhythm:

- **Lunge** — dashes across the arena (dodge with a dash or jump).
- **Slam** — leaps and crashes down, sending ground shockwaves.
- **Volley** — fans out projectiles (phase 2+).

Telegraphs shorten and patterns speed up as it enrages. The arena gate seals
when the fight begins and reopens on victory.

## Run it

**Desktop app (Windows/Linux) via Electron:**

```bash
npm install
npm start           # launches the native window
npm run dist        # builds installers/AppImage into dist/
```

**In a browser (no install):**

```bash
npm run dev         # serves on http://localhost:5173
# then open that URL
```

> ES modules need to be served over http:// (not opened as a `file://`), which
> is why the tiny `tools/serve.mjs` dev server exists. Electron handles this
> automatically.

## Develop & test

The engine is architected so that all **simulation logic is pure** (no browser
APIs), which means the physics, combat, player state machine, and boss AI are
unit-tested in Node — and the whole game is smoke-tested headlessly.

```bash
npm test            # 25 tests: collision, combat, player, boss, full-game run
npm run check       # syntax-check every source file
```

## Architecture

```
src/
├── config.js            # all tuning constants (the "feel" lives here)
├── core/                # engine (pure where possible)
│   ├── math.js  aabb.js        # vectors + collision primitives (tested)
│   ├── input.js loop.js        # input snapshot, fixed-timestep loop
│   ├── camera.js particles.js audio.js
├── world/
│   ├── tilemap.js       # sub-stepped tile collision (tunnel-proof, tested)
│   └── level1.js        # "The Sunken Reliquary" zone
├── combat/combat.js     # pure hit resolution: damage/i-frames/knockback (tested)
├── entities/
│   ├── player.js        # movement + combat FSM (tested)
│   ├── enemy.js         # walker + flyer
│   ├── boss.js          # 3-phase telegraphed FSM (tested)
│   └── projectile.js
├── ui/ hud.js menus.js  # HUD, title/pause/death/victory
├── save.js              # checkpoint persistence (localStorage + fallback)
├── game.js              # state machine + rendering, wires the world
└── main.js              # bootstrap (canvas scaling, loop)
```

The fixed-timestep loop keeps the simulation deterministic across refresh
rates; rendering is decoupled and reads interpolation-free for crisp pixels.

## Extending it

The foundation is built to grow into a real game:

- **More zones** — add a `levelN.js` returning a tilemap + spawns; the engine
  is level-agnostic. A simple room-transition system is the next step toward a
  connected map.
- **Abilities & gating** — new traversal powers (double-jump, cling, super-dash)
  slot into the player FSM; gate zones behind them for true metroidvania flow.
- **More enemies/bosses** — implement the small entity contract
  (`hurtbox()`, `update(dt, world)`, `render(ctx, cam)`) and a boss `_fsm`.
- **Content** — pickups, save rooms, dialogue, a charm/relic system, a map.
- **Art/audio** — swap the procedural primitives for a sprite sheet and tracks.

## Version Godot (jalon 1)

Le jeu est en cours de portage vers **Godot 4** dans `godot/`. Le jalon 1 est un
bac à sable de cinq salles qui enseignent les trois mécaniques propres au jeu :
les ombres portées sont solides, la lumière blesse et l'obscurité soigne, et
l'ombre d'un ennemi vaincu se vole. Le design complet est dans
`docs/superpowers/specs/`.

Prérequis : Linux x86_64, `curl`, `unzip`, `python3`.

```bash
tools/fetch_godot.sh    # installe Godot 4.7.2 et le modèle d'export Linux (reprend si coupé)
tools/godot/godot --path godot                                   # jouer
tools/godot/godot --headless --path godot -s res://tests/run.gd  # tests
tools/export.sh         # build Linux dans dist/linux/
```

Les sprites sont générés par `tools/art/generate.py` (Python + Pillow) ; le
contrat des feuilles de sprites est dans `godot/assets/sprites/README.md`.

### Contrôles

Les boutons de manette sont positionnels : la même disposition vaut pour toutes
les manettes, seuls les noms changent. Les lettres du clavier sont liées à la
position physique des touches et nommées ici en QWERTY (sur AZERTY : ZQSD pour
se déplacer, W pour sauter).

| Action | Clavier | Xbox | PlayStation (PS4/PS5) | Nintendo | Autre manette |
| --- | --- | --- | --- | --- | --- |
| Se déplacer | A / ← / D / → | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle |
| Viser haut / interagir, poser la lanterne | W / ↑ | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle |
| Viser bas / se soigner (maintenir, dans le noir) | S / ↓ | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle |
| Sauter (hauteur variable) | Z / Espace | A | Croix | B | Bouton bas |
| Attaquer | X / J | X | Carré | Y | Bouton gauche |
| Dash | C / K | B / RB | Rond / R1 | A / R | Bouton droit / Bouton d'épaule D |
| Voler une ombre | V / L | Y | Triangle | X | Bouton haut |
| Pouvoir d'ombre volée | F / I | LB | L1 | L | Bouton d'épaule G |
| Pause | Échap | Menu | Options | + | Start |

Ce tableau est produit par
`tools/godot/godot --headless --path godot -s res://tools/print_controls.gd`.

## License

MIT — see [LICENSE](LICENSE).
