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

## The Thirteenth Toll (Godot)

Le jeu est en cours de refonte dans `godot/` sous le titre **The Thirteenth Toll**
(*Le Treizième Coup*) : chaque nuit à minuit, la cloche de Sainte-Vesprée recommence la
même soirée, et Ysolde, la sonneuse, est la seule à s'en souvenir. Le design de
référence est `docs/superpowers/specs/2026-11-26-le-treizieme-coup-design.md`.

On y trouve un écran titre (Continuer / Nouvelle partie ; paramètres : volumes, couleur
du menu, taille de la fenêtre, mise à l'échelle, plein écran, touches), une introduction
racontée à chaque nouvelle partie, cinq armes à cinq niveaux (épée longue, épée courte, lance, arc, hache) débloquées au fil des niveaux d'Ysolde (un par boss abattu)
que l'on enchaîne en changeant d'arme en plein coup, un harpon toujours à portée de main, la parade, la roulade, le double
saut, douze Gigans, la Forge, des Cierges votifs où l'on sauvegarde, et deux boss : la
Bête de Cierge (crypte) et la Jument de Minuit (ville basse).

La fenêtre s'ouvre au plus grand multiple de 480×270 qui tient sur l'écran (« Auto ») ;
on peut choisir une taille fixe, ou « Plein cadre » pour remplir l'écran sans bandes
noires au prix de pixels un peu inégaux. Préférences : `user://settings.cfg` ; partie :
`user://save.cfg`.

Prérequis : Linux x86_64, `curl`, `unzip`, `python3`.

```bash
tools/fetch_godot.sh    # installe Godot 4.7.2 et le modèle d'export Linux (reprend si coupé)
tools/godot/godot --path godot                                   # jouer
tools/godot/godot --headless --path godot -s res://tests/run.gd  # tests
tools/export.sh         # build Linux dans dist/linux/
tools/assets/fetch.sh   # retélécharge les assets libres (images, sons, musiques)
```

Tous les assets tiers sont libres pour un usage commercial ; la liste et les licences
sont dans `CREDITS.md`, les fichiers dans `tools/assets/manifest.tsv`.

### Contrôles

Les boutons de manette sont positionnels : la même disposition vaut pour toutes
les manettes, seuls les noms changent. Les lettres du clavier sont liées à la
position physique des touches et nommées ici en QWERTY (sur AZERTY : ZQSD pour
se déplacer, W pour sauter). Dans les menus, Sauter ou Entrée valide, Roulade ou
Échap revient en arrière.

| Action | Clavier | Xbox | PlayStation (PS4/PS5) | Nintendo | Autre manette |
| --- | --- | --- | --- | --- | --- |
| Se déplacer | A / ← / D / → | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle |
| Viser haut / forger | W / ↑ | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle |
| Viser bas / s'accroupir, coup plongeant | S / ↓ | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle | Stick gauche / Croix directionnelle |
| Sauter (en l'air : double saut) | Z / Espace | A | Croix | B | Bouton bas |
| Attaquer | X / J | X | Carré | Y | Bouton gauche |
| Roulade | C / K | B | Rond | A | Bouton droit |
| Parade | V / L | Y | Triangle | X | Bouton haut |
| Harpon (relancer : projeter ; avec la Lanterne, s'accrocher aux anneaux de lumière) | E / H | RB | R1 | R | Bouton d'épaule D |
| Boire à la gourde (se soigner) | R / U | LT | L2 | ZL | Gâchette G |
| Technique spéciale (coûte de la Ferveur) | G / O | RT | R2 | ZR | Gâchette D |
| Ouvrir le Livre (armes, compétences, techniques, bestiaire, carte) | Tab | Select | Select | Select | Select |
| Ouvrir la carte | M | Stick gauche (clic) | Stick gauche (clic) | Stick gauche (clic) | Stick gauche (clic) |
| Changer d'arme (en plein coup : enchaînement) | F / I | LB | L1 | L | Bouton d'épaule G |
| Pause | Échap | Menu | Options | + | Start |

Ce tableau est produit par
`tools/godot/godot --headless --path godot -s res://tools/print_controls.gd`.

## License

MIT — see [LICENSE](LICENSE).
