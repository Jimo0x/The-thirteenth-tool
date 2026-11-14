# Umbral Hollow — Jalon 1 « Bac à sable » Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Un projet Godot 4 jouable avec le joueur porté depuis la version JS, les trois mécaniques uniques (ombres solides, lumière/obscurité, vol d'ombre) dans 5 salles d'essai, un mob (Porte-lanterne), et un export Linux — pour que le porteur valide le fun des ombres solides.

**Architecture:** La logique de gameplay (mouvement, projection d'ombre, exposition à la lumière, jauge, vol d'ombre) vit dans des classes `RefCounted` pures testées en headless ; les nœuds (`CharacterBody2D`, `Area2D`, `TileMapLayer`) ne font que relier cette logique au moteur. Les salles sont des `.tscn` dont les tuiles viennent d'une disposition ASCII exportée et les entités sont des nœuds enfants.

**Tech Stack:** Godot 4 (dernière stable, GDScript), Python 3 + Pillow 12 pour les sprites, bash.

**Spec:** `docs/superpowers/specs/2026-11-14-umbral-hollow-godot-act1-design.md` (§6, §8, §10, §11 jalon 1)

## Global Constraints

- Moteur : Godot 4 dernière stable, GDScript uniquement ; binaire dans `tools/godot/` (gitignoré).
- Résolution interne 480×270, mise à l'échelle entière (`window/stretch/mode="viewport"`, `window/stretch/scale_mode="integer"`), pixel snap 2D, tuiles 16 px, filtre de texture `Nearest`.
- Valeurs de départ PHYS/COMBAT : celles de `src/config.js`, copiées à l'identique dans `Tuning`.
- Le saut mural est **désactivé par défaut** (`PlayerMotor.wall_jump_unlocked = false`) ; activable via une variable du bac à sable pour les tests.
- Vocabulaire interdit dans le code et l'UI : « soul », « mask », « bench », « hollow knight ». Utiliser `darkness`, `flames`, `sundial`.
- Aucune image générée par IA ; tout sprite sort de `tools/art/`.
- Tout le projet Godot sous `godot/` ; la version JS n'est pas touchée.
- Couches physiques : 1 `world`, 2 `player`, 3 `shadow` (masque du joueur uniquement), 4 `enemy`, 5 `hitbox`, 6 `hazard`.
- Travail sur la branche `godot-milestone-1` (ne pas committer sur `main`).

## Review Focus

1. Une ombre qui apparaît/grandit sur le joueur ne doit jamais le laisser coincé dans un mur ou une autre ombre → test dans la Task 6.
2. Éteindre la lumière pendant que le joueur est debout sur une ombre : il tombe normalement, pas de téléportation → test dans la Task 6.
3. Mourir par la lumière dans une salle : réapparition au point `start` avec PV pleins, jauge à 0, ombre volée perdue → test dans la Task 7.
4. Le joueur à la manette : chaque action a un événement clavier **et** manette → test dans la Task 3.
5. Absorber une ombre au moment exact où elle se dissipe : soit volée, soit perdue, jamais les deux (pas de double mort / double charge) → test dans la Task 9.

---

### Task 1: Installer Godot, créer le projet et le lanceur de tests

**Files:**
- Create: `tools/fetch_godot.sh`, `godot/project.godot`, `godot/tests/run.gd`, `godot/tests/test_smoke.gd`, `godot/icon.svg`
- Modify: `.gitignore` (ajouter `tools/godot/`, `godot/.godot/`, `tools/art/.venv/`)

**Interfaces:**
- Produces: commande de test `tools/godot/godot --headless --path godot -s res://tests/run.gd` ; code de sortie 0 si tout passe, 1 sinon. Chaque fichier `godot/tests/test_*.gd` `extends RefCounted`, ses méthodes `test_*()` sont appelées ; helper d'assertion fourni par le lanceur via `var t` injecté (`t.eq(a, b, msg)`, `t.ok(cond, msg)`, `t.near(a, b, eps, msg)`).

- [ ] **Step 1:** `git switch -c godot-milestone-1`.
- [ ] **Step 2:** Écrire `tools/fetch_godot.sh` : lit `https://api.github.com/repos/godotengine/godot/releases/latest`, télécharge `Godot_v<ver>-stable_linux.x86_64.zip` dans `tools/godot/` (lien `tools/godot/godot`), et `Godot_v<ver>-stable_export_templates.tpz` décompressé dans `~/.local/share/godot/export_templates/<ver>.stable/`. Idempotent (ne retélécharge pas si présent). Lancer ; attendu : `tools/godot/godot --version` affiche `4.x.stable…`.
- [ ] **Step 3:** Écrire `godot/project.godot` : nom « Umbral Hollow », 480×270, fenêtre 1440×810, stretch viewport/integer, `rendering/2d/snap/snap_2d_transforms_to_pixel=true`, filtre par défaut Nearest, noms des 6 couches physiques des contraintes.
- [ ] **Step 4:** Écrire `godot/tests/run.gd` (`extends SceneTree`) : parcourt `res://tests/test_*.gd`, instancie, injecte `t`, appelle chaque `test_*`, imprime `PASS/FAIL <fichier>::<test> <message>`, puis `quit(0|1)`. Et `test_smoke.gd` avec `test_truth(): t.ok(true, "")` plus `test_fails_on_purpose(): t.ok(false, "smoke")`.
- [ ] **Step 5:** Lancer la commande de test ; attendu : 1 PASS, 1 FAIL, code de sortie 1. Supprimer `test_fails_on_purpose` ; relancer ; attendu : code 0.
- [ ] **Step 6:** Commit `chore(godot): bootstrap Godot project and headless test runner`.

### Task 2: Tuning et PlayerMotor (logique de mouvement pure)

**Files:**
- Create: `godot/scripts/core/tuning.gd`, `godot/scripts/player/player_motor.gd`, `godot/scripts/player/motor_input.gd`
- Test: `godot/tests/test_player_motor.gd`

**Interfaces:**
- Produces:
  - `class_name Tuning` : constantes `PHYS: Dictionary`, `COMBAT: Dictionary` (clés et valeurs de `src/config.js`), plus `DARKNESS` (Task 7) et `STEAL` (Task 9) ajoutés plus tard.
  - `class_name MotorInput extends RefCounted` : `left, right, up, down, jump_pressed, jump_held, dash_pressed: bool`.
  - `class_name PlayerMotor extends RefCounted` : champs `velocity: Vector2`, `facing: int`, `state: StringName` (`&"idle" &"run" &"jump" &"fall" &"dash" &"wall"`), `wall_jump_unlocked: bool = false`, `dash_invulnerable: bool`. Méthode `step(input: MotorInput, on_floor: bool, wall_dir: int, dt: float) -> void` où `wall_dir` vaut -1/0/1 (mur touché). Le nœud appelle ensuite `move_and_slide` avec `velocity`.

- [ ] **Step 1: Tests** (portés de `test/player.test.mjs`, valeurs de `Tuning.PHYS`) :
  - `test_gravity_accelerates_fall` : 10 pas de 1/60 en l'air → `velocity.y > 0` et `<= PHYS.maxFall`.
  - `test_run_accelerates_and_sets_facing` : `left=true` au sol, 30 pas → `velocity.x` proche de `-PHYS.runSpeed` (eps 1), `facing == -1`.
  - `test_jump_from_ground` : `jump_pressed` au sol → `velocity.y == -PHYS.jumpSpeed`.
  - `test_coyote_jump` : 3 pas en l'air (0,05 s < 0,09) après avoir quitté le sol puis `jump_pressed` → saute ; 8 pas (> 0,09 s) → ne saute pas.
  - `test_jump_buffer` : `jump_pressed` en l'air 0,05 s avant `on_floor=true` → saute à l'atterrissage.
  - `test_variable_jump_cut` : après le saut, `jump_held=false` → `velocity.y == -PHYS.jumpSpeed * PHYS.jumpCutMul` (à un pas de gravité près, eps 20).
  - `test_dash_speed_and_invulnerability` : `dash_pressed` → `velocity.x == facing * PHYS.dashSpeed`, `dash_invulnerable == true`, `state == &"dash"` ; après `PHYS.dashTime` → invulnérabilité finie.
  - `test_wall_slide_caps_fall` : `wall_dir=1`, `right=true`, en chute → `velocity.y <= PHYS.wallSlideSpeed`.
  - `test_wall_jump_locked_by_default` : glissade + `jump_pressed` → pas de saut mural ; avec `wall_jump_unlocked=true` → `velocity == Vector2(-PHYS.wallJumpX, -PHYS.wallJumpY)` (pour `wall_dir=1`).
- [ ] **Step 2:** Lancer ; attendu : FAIL (classes absentes).
- [ ] **Step 3:** Implémenter `Tuning`, `MotorInput`, `PlayerMotor.step` en suivant la logique de `src/entities/player.js` `_updateNormal`/`_updateDash` (approche linéaire `move_toward`).
- [ ] **Step 4:** Lancer ; attendu : tout PASS.
- [ ] **Step 5:** Commit `feat(player): port movement motor from JS`.

### Task 3: Nœud Player, combat de base, caméra, contrôles

**Files:**
- Create: `godot/scripts/core/controller_glyphs.gd`, `godot/scripts/core/input_device.gd` (autoload `InputDevice`), `godot/tests/test_controller_glyphs.gd`, `godot/scenes/player/player.tscn`, `godot/scripts/player/player.gd`, `godot/scripts/player/health.gd`, `godot/scripts/core/game_feel.gd` (autoload `GameFeel` : hit-stop, screen-shake)
- Modify: `godot/project.godot` (input map, autoload)
- Test: `godot/tests/test_health.gd`, `godot/tests/test_input_map.gd`, `godot/tests/test_player_scene.gd`

**Interfaces:**
- Consumes: `PlayerMotor`, `MotorInput`, `Tuning`.
- Produces:
  - Actions d'entrée : `move_left move_right move_up move_down jump attack dash steal shadow_power pause`. Clavier : ←→↑↓/QD-ZS-AD-WS (QWERTY et AZERTY), `jump` Z/Espace, `attack` X/J, `dash` C/K, `steal` V/L, `shadow_power` F/I, `pause` Échap. Manette : stick gauche + croix, A=jump, X=attack, B et RB=dash, Y=steal, LB=shadow_power, Start=pause. **Interagir = `move_up` pressé en chevauchant un interactable** (pas d'action dédiée).
  - **Manettes** : Godot utilise la base SDL ; les index `JOY_BUTTON_*` sont positionnels (bas = A/Croix, droite = B/Rond, gauche = X/Carré, haut = Y/Triangle), donc une seule input map couvre Xbox (360/One/Series), PS4, PS5, Switch Pro et manettes génériques XInput/DirectInput. Zone morte des sticks 0,25.
  - `class_name ControllerGlyphs` (statique) : `enum Family { KEYBOARD, XBOX, PLAYSTATION, NINTENDO, GENERIC }` ; `static func family_from_name(joy_name: String) -> Family` (insensible à la casse : contient « xbox »/« xinput » → XBOX ; « ps4 »/« ps5 »/« dualshock »/« dualsense »/« playstation »/« sony » → PLAYSTATION ; « nintendo »/« switch »/« pro controller » → NINTENDO ; sinon GENERIC) ; `static func label(action: StringName, family: Family) -> String` (ex. `jump` : XBOX « A », PLAYSTATION « Croix », NINTENDO « B », GENERIC « Bouton bas », KEYBOARD « Z / Espace »). Autoload `InputDevice` : famille courante = dernier périphérique utilisé (clavier ou manette), mise à jour à chaque événement et au branchement (`Input.joy_connection_changed`), signal `family_changed`. Les invites à l'écran utilisent `label()`.
  - `class_name Health extends RefCounted` : `max_hp: int = 5`, `hp`, `iframes: float`, `damage(amount: int) -> bool` (false si i-frames ou mort), `heal(amount: int)`, `tick(dt)`, `is_dead() -> bool`. I-frames = `COMBAT.hurtIFrames`.
  - `player.gd` (`class_name Player extends CharacterBody2D`, groupe `player`) : `health: Health`, `motor: PlayerMotor`, signal `died`, signal `hit_enemy(enemy: Node)`, `func hurt(amount: int, from_x: float) -> void`, `func respawn_at(pos: Vector2) -> void`. Hitbox d'attaque `Area2D` (couche 5) : latérale (portée 26 × 22 de large), haute, basse ; l'attaque basse en l'air qui touche un ennemi ou un piège donne `velocity.y = -PHYS.jumpSpeed * 0.85` (rebond). Masque de collision : couches 1 et 3. Camera2D enfant, lissage, limites fixées par la salle.

- [ ] **Step 1: Tests**
  - `test_health.gd` : `test_damage_then_iframes` (dégâts 1 → hp 4 ; second coup immédiat ignoré ; après `tick(COMBAT.hurtIFrames)` → accepté), `test_heal_caps_at_max`, `test_dead_at_zero`.
  - `test_controller_glyphs.gd` : `test_family_detection` (« Xbox Series X Controller » → XBOX, « PS5 Controller » → PLAYSTATION, « DualShock 4 » → PLAYSTATION, « Nintendo Switch Pro Controller » → NINTENDO, « USB Gamepad » → GENERIC), `test_labels_per_family` (`label(&"jump", PLAYSTATION) == "Croix"`, `label(&"jump", XBOX) == "A"`, chaque action a un label non vide pour chaque famille).
  - `test_input_map.gd` : `test_every_action_has_keyboard_and_joypad` — pour chaque action listée, `InputMap.action_get_events` contient au moins un `InputEventKey` et au moins un `InputEventJoypadButton` ou `InputEventJoypadMotion`.
  - `test_player_scene.gd` : instancier `player.tscn` au-dessus d'un `StaticBody2D` plat dans un `SubViewport`/arbre de test, simuler 60 frames physiques → `is_on_floor()` vrai. Le lanceur doit permettre d'attendre des frames physiques : ajouter `await t.physics_frames(n)` dans `run.gd`.
- [ ] **Step 2:** Lancer ; attendu : FAIL.
- [ ] **Step 3:** Implémenter `Health`, l'input map dans `project.godot`, `player.gd`/`player.tscn` (sprite temporaire : `ColorRect` 10×14, remplacé à la Task 10), `GameFeel` (hit-stop 0,06 s via `Engine.time_scale`, shake par décalage de la Camera2D).
- [ ] **Step 4:** Lancer ; attendu : PASS.
- [ ] **Step 5:** Commit `feat(player): player node, melee, camera, input map`.

### Task 4: Salles — disposition ASCII, tuiles, transitions

**Files:**
- Create: `godot/scripts/world/room.gd`, `godot/scripts/world/room_layout.gd`, `godot/scripts/world/room_exit.gd`, `godot/scripts/world/game.gd` (scène principale qui charge les salles), `godot/scenes/game.tscn`, `godot/scenes/rooms/test_room.tscn`
- Test: `godot/tests/test_room_layout.gd`

**Interfaces:**
- Produces:
  - `class_name RoomLayout extends RefCounted` : `static func parse(text: String) -> RoomLayout` ; `width: int`, `height: int`, `cell(x: int, y: int) -> int` avec constantes `EMPTY=0 SOLID=1 ONE_WAY=2 HAZARD=3`. Légende : `.` vide, `#` plein, `-` traversable par dessous, `^` piège. Les lignes de longueur inégale sont une erreur (`push_error` + layout vide), pas complétées en silence.
  - `class_name Room extends Node2D` : `@export_multiline var layout: String`, `@export var room_id: StringName`. À `_ready`, construit un `TileMapLayer` (TileSet généré en code depuis `res://assets/sprites/tiles.png`, 16 px : index 0 plein, 1 traversable avec collision one-way, 2 piège sur la couche 6), fixe les limites de caméra, enregistre les `Marker2D` du groupe `spawn` par nom. `func spawn_position(name: StringName) -> Vector2`.
  - `class_name RoomExit extends Area2D` : `@export var target_room: String` (chemin de scène), `@export var target_spawn: StringName`.
  - `game.gd` : `func load_room(path: String, spawn: StringName) -> void` ; démarre sur `res://scenes/rooms/sandbox_01.tscn` spawn `&"start"` ; à la mort du joueur → `respawn_at(spawn_position(&"start"))`.

- [ ] **Step 1: Tests** : `test_parse_dimensions_and_cells` (une grille 4×3 connue → `width==4`, `height==3`, `cell(0,2)==SOLID`, `cell(1,1)==ONE_WAY`, `cell(2,1)==HAZARD`), `test_ragged_layout_is_rejected` (lignes inégales → `width==0`), `test_room_spawn_lookup` (instancier `test_room.tscn` → `spawn_position(&"start")` égal à la position du marqueur).
- [ ] **Step 2:** Lancer ; FAIL.
- [ ] **Step 3:** Implémenter (tuiles temporaires : générer un `tiles.png` 48×16 uni par le script de la Task 10 si déjà là, sinon un PNG placeholder commité, remplacé Task 10).
- [ ] **Step 4:** Lancer ; PASS. Lancer le jeu (`tools/godot/godot --path godot`) : on court et saute dans `test_room`.
- [ ] **Step 5:** Commit `feat(world): ASCII rooms, tileset, room transitions`.

### Task 5: Projection d'ombre et ombres solides

**Files:**
- Create: `godot/scripts/light/shadow_projection.gd`, `godot/scripts/light/light_source.gd`, `godot/scripts/light/shadow_caster.gd`, `godot/scripts/light/shadow_world.gd`
- Test: `godot/tests/test_shadow_projection.gd`

**Interfaces:**
- Produces:
  - `class_name ShadowProjection` (statique) :
    - `const PLAYER_Z := 1.0`, `const MAX_SCALE := 4.0`.
    - `static func scale_factor(light_z: float, caster_z: float) -> float` = `light_z / (light_z - caster_z)`, plafonné à `MAX_SCALE` ; retourne `0.0` si `caster_z <= 0` ou `caster_z >= light_z` (configuration invalide : pas d'ombre).
    - `static func project(caster: PackedVector2Array, light_pos: Vector2, light_z: float, caster_z: float) -> PackedVector2Array` : chaque point `p` → `light_pos + (p - light_pos) * s` ; tableau vide si `s == 0`.
  - `class_name LightSource extends Node2D` (groupe `light`) : `@export var z := 2.0`, `@export var radius := 120.0`, `@export var cone_half_angle := PI` (PI = cercle), `@export var direction := Vector2.RIGHT`, `@export var enabled := true` ; signal `changed` émis quand position, z ou enabled change. Visuel : `PointLight2D` enfant.
  - `class_name ShadowCaster extends Node2D` (groupe `shadow_caster`) : `@export var polygon: PackedVector2Array` (coordonnées locales), `@export var z := 0.5`. Visuel : `LightOccluder2D` + sprite de l'objet.
  - `class_name ShadowWorld extends Node2D` (un par salle) : à chaque frame physique où une lumière a émis `changed`, recalcule pour chaque paire (lumière active, objet dans son rayon) le polygone projeté, et maintient un `StaticBody2D` sur la **couche 3** avec un `CollisionPolygon2D` par ombre, plus un `Polygon2D` noir pour le rendu sur l'écran. `func shadow_polygons() -> Array[PackedVector2Array]` (coordonnées globales).

- [ ] **Step 1: Tests** :
  - `test_scale_factor_values` : `scale_factor(2.0, 1.0) == 2.0` ; `scale_factor(3.0, 1.0) == 1.5` ; `scale_factor(2.0, 1.9) == 4.0` (plafond) ; `scale_factor(2.0, 2.0) == 0.0` ; `scale_factor(2.0, 0.0) == 0.0`.
  - `test_project_scales_around_light` : carré `[(10,0),(20,0),(20,10),(10,10)]`, lumière en `(0,0)`, z 2 / 1 → `[(20,0),(40,0),(40,20),(20,20)]`.
  - `test_moving_light_sideways_shifts_shadow` : même carré, lumière en `(30,0)` → le premier point vaut `(-10,0)`.
  - `test_invalid_depth_gives_no_shadow` : `caster_z >= light_z` → tableau vide.
  - `test_shadow_body_is_on_shadow_layer_only` : instancier une salle de test avec une lumière et un objet → le `StaticBody2D` de `ShadowWorld` a `collision_layer == 1 << 2` (couche 3).
- [ ] **Step 2:** Lancer ; FAIL.
- [ ] **Step 3:** Implémenter.
- [ ] **Step 4:** Lancer ; PASS. Vérifier à l'œil dans `test_room` avec une lampe + une grille : on peut marcher sur l'ombre.
- [ ] **Step 5:** Commit `feat(light): screen-model shadow projection with solid shadows`.

### Task 6: Ne jamais coincer le joueur

**Files:**
- Create: `godot/scripts/light/overlap_resolver.gd`
- Modify: `godot/scripts/light/shadow_world.gd`
- Test: `godot/tests/test_overlap_resolver.gd`, `godot/tests/test_shadow_scene.gd`

**Interfaces:**
- Consumes: `ShadowWorld.shadow_polygons()`.
- Produces: `class_name OverlapResolver` (statique) : `static func resolve(body: Rect2, shadows: Array[PackedVector2Array], solids: Array[Rect2], max_push: int = 48) -> Variant` → `Vector2` (décalage minimal) ou `null` si aucune position libre.

Algorithme (non déterminé par la signature) : tester les décalages entiers dans l'ordre haut, gauche, droite, bas, de 1 à `max_push` pixels, en alternant les directions à chaque distance (d=1 : haut, gauche, droite, bas ; d=2 : …) ; retourner le premier décalage tel que le rect décalé ne chevauche ni une ombre (`Geometry2D.intersect_polygons` avec le rect en polygone, non vide) ni un solide. `ShadowWorld` appelle `resolve` après chaque recalcul ; si `null`, il désactive la collision de cette ombre pour le joueur jusqu'à ce que le joueur ne la chevauche plus (échappatoire), et `push_warning` le nom de la salle et de l'objet pour corriger le level design.

- [ ] **Step 1: Tests** :
  - `test_no_overlap_returns_zero` → `Vector2.ZERO`.
  - `test_pushes_up_when_shadow_grows_under_feet` : rect joueur 10×14 dont les 3 px du bas chevauchent une ombre → `Vector2(0,-3)`.
  - `test_avoids_walls_when_pushing` : ombre qui chevauche et mur au-dessus → décalage latéral, jamais dans le mur.
  - `test_returns_null_when_boxed_in` : solides tout autour à 1 px → `null`.
  - `test_player_falls_when_light_turns_off` (`test_shadow_scene.gd`) : joueur debout sur une ombre, `light.enabled = false`, 30 frames physiques → `position.y` a augmenté et `position.x` n'a pas bougé de plus de 1 px.
  - `test_player_never_inside_shadow_after_growth` : lumière qui se rapproche pendant 60 frames sous le joueur → à chaque frame, le rect du joueur ne chevauche aucune ombre active.
- [ ] **Step 2:** Lancer ; FAIL.
- [ ] **Step 3:** Implémenter.
- [ ] **Step 4:** Lancer ; PASS.
- [ ] **Step 5:** Commit `feat(light): push player out of growing shadows, never trap`.

### Task 7: Lumière blesse, obscurité soigne

**Files:**
- Create: `godot/scripts/light/light_exposure.gd`, `godot/scripts/player/darkness_gauge.gd`, `godot/scenes/ui/hud.tscn`, `godot/scripts/ui/hud.gd`
- Modify: `godot/scripts/core/tuning.gd`, `godot/scripts/player/player.gd`
- Test: `godot/tests/test_light_exposure.gd`, `godot/tests/test_darkness_gauge.gd`, `godot/tests/test_respawn.gd`

**Interfaces:**
- Consumes: `LightSource`, `ShadowCaster`, `Health`.
- Produces:
  - `Tuning.DARKNESS = { max = 9, per_hit = 2, dark_gain_per_s = 0.5, light_drain_per_s = 2.0, light_damage_interval = 1.5, heal_cost = 3, heal_time = 0.6, heal_amount = 1 }`.
  - `class_name LightExposure` (statique) : `static func is_lit(point: Vector2, lights: Array[Dictionary], occluders: Array[PackedVector2Array]) -> bool`. Chaque lumière : `{pos: Vector2, radius: float, direction: Vector2, cone_half_angle: float, enabled: bool}`. Vrai si au moins une lumière active a `point` dans son rayon et son cône **et** que le segment `point → pos` ne coupe aucun occluder (`Geometry2D.intersect_polyline_with_polygon`). Les murs de tuiles sont ajoutés comme occluders par le nœud (rects de la couche 1).
  - `class_name DarknessGauge extends RefCounted` : `value: float`, `func tick(dt: float, lit: bool) -> int` (retourne les PV à retirer ce pas : en lumière, vide la jauge puis 1 PV toutes les `light_damage_interval` s tant qu'elle est vide ; dans le noir, gagne `dark_gain_per_s`), `func add_hit()`, `func can_heal(lit: bool) -> bool` (`not lit and value >= heal_cost`), `func spend_heal()`, `func reset()`.
  - `Player` : est « dans le noir » si `not is_lit(...)` **ou** s'il touche un corps de la couche 3 (`test_move` de 1 px vers le bas et les deux côtés). Soin : maintenir `move_down` au sol, immobile, `can_heal` vrai, pendant `heal_time`. Indicateur : particules de fumée quand lit. Mort → `game.gd` appelle `respawn_at(start)`, `health.hp = max_hp`, `darkness.reset()`, ombre volée effacée.
  - HUD : 5 flammes noires (PV), jauge d'obscurité, icône d'ombre volée + charges.

- [ ] **Step 1: Tests** :
  - `test_light_exposure.gd` : `test_inside_radius_is_lit`, `test_outside_radius_is_dark`, `test_occluder_blocks_light` (carré entre point et lumière → false), `test_outside_cone_is_dark` (cône demi-angle 0,3 rad orienté à droite, point à gauche → false), `test_disabled_light_is_dark`.
  - `test_darkness_gauge.gd` : `test_hit_adds_two_capped_at_nine`, `test_dark_gains_slowly` (2 s dans le noir depuis 0 → 1,0), `test_light_drains_then_damages` (depuis 4 : 2 s de lumière → 0 et 0 PV ; 1,5 s de plus → retourne 1 au total), `test_cannot_heal_in_light` (valeur 9, lit → false), `test_heal_costs_three`.
  - `test_respawn.gd` : joueur dans une salle de test entièrement éclairée, avancer la simulation jusqu'à la mort → position == spawn `start`, `hp == 5`, `darkness.value == 0`, ombre volée nulle.
- [ ] **Step 2:** Lancer ; FAIL.
- [ ] **Step 3:** Implémenter.
- [ ] **Step 4:** Lancer ; PASS.
- [ ] **Step 5:** Commit `feat(light): light burns, darkness heals, HUD`.

### Task 8: Objets manipulables

**Files:**
- Create: `godot/scripts/props/portable_lantern.gd`, `godot/scripts/props/rail_lamp.gd`, `godot/scripts/props/lever.gd`, `godot/scripts/props/mirror.gd`, `godot/scripts/props/shutter.gd`, `godot/scripts/props/interactable.gd`, scènes `.tscn` correspondantes dans `godot/scenes/props/`
- Test: `godot/tests/test_props.gd`

**Interfaces:**
- Consumes: `LightSource`, `LightExposure`.
- Produces:
  - `class_name Interactable extends Area2D` : signal `interacted(by: Player)` ; le joueur l'émet quand `move_up` est pressé en chevauchement.
  - `PortableLantern` : contient une `LightSource` à `z = ShadowProjection.PLAYER_Z + 1.0`, rayon 80 ; interagir = ramasser (portée au-dessus de la tête) / poser.
  - `RailLamp` : `@export var start: Vector2`, `@export var end: Vector2`, `@export var speed := 40.0` (px/s) ; `@export var depth_rail := false`, `@export var z_min := 1.2`, `@export var z_max := 3.0`, `@export var z_speed := 0.5` (/s). `func set_moving(dir: int)` (-1/0/1). Ne dépasse jamais les bornes.
  - `Lever` : `@export var target: NodePath` (une `RailLamp`) ; interagir bascule la direction du rail (-1 ↔ 1).
  - `Mirror` : `@export var angle_step := PI / 4` ; un coup d'attaque tourne de `angle_step`. Possède une `LightSource` secondaire (demi-angle 25° = 0,436 rad, rayon 160) active seulement si `LightExposure.is_lit(position, autres_lumières, occluders)` ; son `z` = celui de la lumière qui l'éclaire la plus proche.
  - `Shutter` : `@export var target: NodePath` (une `LightSource`) ; interagir bascule `enabled`.

- [ ] **Step 1: Tests** : `test_rail_lamp_clamps_to_end` (3 s à 40 px/s sur un rail de 100 px → position == `end`), `test_depth_rail_clamps_z` (10 s à 0,5/s → `z == z_max`), `test_lever_reverses_rail`, `test_mirror_rotates_on_hit` (direction après un coup = `Vector2.RIGHT.rotated(PI/4)`), `test_mirror_inactive_without_light`, `test_mirror_active_when_lit`, `test_shutter_toggles_light`.
- [ ] **Step 2:** Lancer ; FAIL.
- [ ] **Step 3:** Implémenter.
- [ ] **Step 4:** Lancer ; PASS.
- [ ] **Step 5:** Commit `feat(props): lantern, rail and depth lamps, lever, mirror, shutter`.

### Task 9: Porte-lanterne et vol d'ombre

**Files:**
- Create: `godot/scripts/enemies/enemy.gd`, `godot/scripts/enemies/lantern_bearer.gd`, `godot/scenes/enemies/lantern_bearer.tscn`, `godot/scripts/combat/shadow_wisp.gd`, `godot/scenes/combat/shadow_wisp.tscn`, `godot/scripts/combat/stolen_shadow.gd`
- Modify: `godot/scripts/core/tuning.gd`, `godot/scripts/player/player.gd`
- Test: `godot/tests/test_steal.gd`

**Interfaces:**
- Consumes: `Player.hit_enemy`, `Health`, `LightSource`, `DarknessGauge.add_hit`.
- Produces:
  - `Tuning.STEAL = { stun_time = 1.5, charges = 3, flash_radius = 64.0, flash_stun = 1.0 }`.
  - `class_name Enemy extends CharacterBody2D` (couche 4, masque 1) : `health: Health`, `@export var stolen_power: StringName`, `func take_hit(dmg: int, from_x: float)`, `func stun(seconds: float)`, état `&"stunned"` à 0 PV pendant `stun_time` puis mort ; à l'entrée en étourdissement, instancie un `ShadowWisp`.
  - `class_name LanternBearer extends Enemy` : PV 3, patrouille à 30 px/s entre deux bords, fait demi-tour au vide, `LightSource` enfant rayon 72 (z 2.0), dégâts de contact 1, `stolen_power = &"flash"`.
  - `class_name ShadowWisp extends Area2D` : `power: StringName`, `func absorb() -> StringName` (retourne le pouvoir **une seule fois**, puis `&""` ; se libère), disparaît après `stun_time`.
  - `class_name StolenShadow extends RefCounted` : `power: StringName`, `charges: int` ; `static func of(power) -> StolenShadow` (charges = 3) ; `func use() -> bool`.
  - `Player` : `steal` en chevauchant un `ShadowWisp` → `stolen = StolenShadow.of(wisp.absorb())` (remplace l'ancienne) ; `shadow_power` → si `stolen.use()`, exécute le pouvoir. `&"flash"` : `stun(flash_stun)` sur chaque `Enemy` à moins de `flash_radius`.

- [ ] **Step 1: Tests** : `test_enemy_stuns_at_zero_hp_then_dies` (3 coups → état stunned ; après 1,5 s → libéré), `test_wisp_absorbs_once` (deux `absorb()` → `&"flash"` puis `&""`), `test_absorb_on_dissipation_frame` (avancer jusqu'à `stun_time` exact et absorber le même pas → soit pouvoir obtenu et ennemi mort une fois, soit rien ; jamais deux morts ni une charge sans ennemi), `test_stolen_shadow_three_charges` (`use()` ×4 → true, true, true, false), `test_new_steal_replaces_old`, `test_flash_stuns_nearby_only` (ennemi à 50 px → étourdi, à 80 px → non).
- [ ] **Step 2:** Lancer ; FAIL.
- [ ] **Step 3:** Implémenter.
- [ ] **Step 4:** Lancer ; PASS.
- [ ] **Step 5:** Commit `feat(combat): lantern bearer, shadow wisps, stolen shadows`.

### Task 10: Sprites pixel art générés par script

**Files:**
- Create: `tools/art/requirements.txt` (`pillow>=12`), `tools/art/generate.py`, `tools/art/silhouette.py` (primitives de silhouette, liseré, yeux), `godot/assets/sprites/README.md`, `godot/scripts/core/sprite_sheet.gd`, PNG produits sous `godot/assets/sprites/`
- Modify: `godot/scenes/player/player.tscn`, `godot/scenes/enemies/lantern_bearer.tscn`, scènes de props
- Test: `tools/art/test_generate.py`, `godot/tests/test_sprite_sheet.gd`

**Interfaces:**
- Produces:
  - Fichiers et tailles de cadre (contrat de remplacement par un artiste, à recopier dans le README) :
    - `player.png`, cadre 24×24 ; une ligne par animation dans cet ordre, nombre de cadres : `idle 4, run 6, jump 2, fall 2, attack_side 3, attack_up 3, attack_down 3, dash 3, hurt 2, heal 4, death 6`.
    - `lantern_bearer.png`, cadre 32×32 : `walk 6, stunned 3, death 5`.
    - `tiles.png` 48×16 : plein, traversable, piège.
    - `props.png`, cadre 16×16 : `lantern, rail_lamp, lever_off, lever_on, mirror, shutter_open, shutter_closed, cage, pillar`.
    - `bg_reliquary_far.png`, `bg_reliquary_mid.png`, `bg_reliquary_near.png`, 480×270 (parallaxe).
  - Style (spec §3.4) : personnages en silhouettes noires (`#08070c`), liseré d'une couleur de zone (Reliquaire : ambre `#e8a64a` côté lumière), yeux lumineux (`#bfefff` pour l'Ombre) ; décors en dégradés indigo/sarcelle avec vitraux ambre et rayons, brume. Palette indexée par zone dans `generate.py`.
  - `class_name SpriteSheet` (statique) : `static func build(texture: Texture2D, frame: Vector2i, anims: Array) -> SpriteFrames` où `anims` est `[[name: StringName, count: int, fps: float, loop: bool], ...]` dans l'ordre des lignes.

- [ ] **Step 1: Tests** : `test_generate.py` — après `generate.py --out <tmp>`, chaque fichier existe avec les dimensions exactes (ex. `player.png` = (24×6, 24×11) : largeur = cadre × max(cadres), hauteur = cadre × nb d'animations) et la silhouette n'utilise que la palette déclarée. `test_sprite_sheet.gd` — `build` sur `player.png` → `SpriteFrames` avec `get_frame_count(&"run") == 6`.
- [ ] **Step 2:** Lancer (`python3 -m venv tools/art/.venv && tools/art/.venv/bin/pip install -r tools/art/requirements.txt && tools/art/.venv/bin/python -m pytest tools/art` puis la commande Godot) ; FAIL.
- [ ] **Step 3:** Implémenter `generate.py` (silhouettes construites à partir de formes paramétrées par cadre — torse, tête, cape, membres — pour que les animations soient cohérentes), `SpriteSheet`, brancher `AnimatedSprite2D` dans les scènes à la place des `ColorRect`, et la parallaxe (`Parallax2D`) dans `room.gd`.
- [ ] **Step 4:** Lancer les deux suites ; PASS. Lancer le jeu et regarder chaque animation.
- [ ] **Step 5:** Commit `feat(art): generated shadow-puppet pixel art and sprite sheet loader`.

### Task 11: Les 5 salles du bac à sable

**Files:**
- Create: `godot/scenes/rooms/sandbox_01.tscn` … `sandbox_05.tscn`
- Test: `godot/tests/test_sandbox_rooms.gd`

**Interfaces:**
- Consumes: tout ce qui précède.

Chaque salle enseigne une chose, enchaînées par des `RoomExit` :
1. **sandbox_01** — déplacement, puis un gouffre franchissable uniquement sur l'ombre d'une grille projetée par une **lampe sur rail** (levier).
2. **sandbox_02** — **rail de profondeur** : rapprocher la lampe agrandit l'ombre d'un pilier jusqu'à atteindre un rebord haut.
3. **sandbox_03** — **lumière qui blesse / noir qui soigne** : couloir éclairé à traverser d'abri d'ombre en abri d'ombre, avec une **lanterne portable** à poser pour créer un pont puis reprendre.
4. **sandbox_04** — **miroir + volet** : orienter le miroir pour projeter l'ombre d'une cage en escalier ; fermer un volet pour supprimer une zone de lumière mortelle.
5. **sandbox_05** — arène avec 3 **Porte-lanternes** : voler une ombre, utiliser le flash ; sortie qui revient à sandbox_01.

- [ ] **Step 1: Tests** : pour chaque salle, `test_<room>_loads` — instanciation sans erreur, spawn `start` existe et le rect du joueur n'y chevauche ni tuile pleine ni ombre active ; chaque `RoomExit.target_room` pointe vers une scène existante avec le `target_spawn` correspondant.
- [ ] **Step 2:** Lancer ; FAIL.
- [ ] **Step 3:** Construire les salles.
- [ ] **Step 4:** Lancer ; PASS. **Jouer les 5 salles de bout en bout** : chacune doit être terminable sans saut mural.
- [ ] **Step 5:** Commit `feat(sandbox): five teaching rooms for milestone 1`.

### Task 12: Export Linux et documentation

**Files:**
- Create: `godot/export_presets.cfg` (preset « Linux », x86_64, sortie `../dist/linux/umbral-hollow.x86_64`), `tools/export.sh`
- Modify: `README.md` (section « Version Godot (jalon 1) » : prérequis, `tools/fetch_godot.sh`, lancer, tests, export, tableau des contrôles en 4 colonnes : Clavier, Xbox, PlayStation (PS4/PS5), Nintendo/générique — généré à partir de `ControllerGlyphs.label`, avec `steal`/`shadow_power`/interagir), `.gitignore` (`dist/` déjà présent)

- [ ] **Step 1:** Écrire le preset et `tools/export.sh` (`tools/godot/godot --headless --path godot --export-release "Linux" ../dist/linux/umbral-hollow.x86_64`).
- [ ] **Step 2:** Lancer `tools/export.sh` ; attendu : fichier produit, code 0.
- [ ] **Step 3:** Lancer `dist/linux/umbral-hollow.x86_64 --headless --quit-after 300` ; attendu : code 0, aucune ligne `ERROR` dans la sortie.
- [ ] **Step 4:** Lancer toute la suite de tests Godot et Python ; attendu : tout PASS.
- [ ] **Step 5:** Mettre à jour le README ; commit `build: Linux export and Godot README`.
- [ ] **Step 6:** Remettre la main au porteur pour qu'il joue le bac à sable (validation du jalon 1, spec §11).
