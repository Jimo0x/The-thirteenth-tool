# Jalon 2A — « Le jeu prend vie » — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Faire passer le bac à sable du jalon 1 à un vrai début de jeu : art et animations au niveau visé, ennemis qui attaquent, cinq mobs, son et musique, menus, sauvegarde, cinématique d'ouverture doublée, et huit salles du Reliquaire aux structures variées.

**Architecture:** On garde le découpage du jalon 1 : logique pure en `RefCounted` testée sans scène, nœuds fins autour. Trois nouveaux autoloads (`Audio`, `SaveGame`, `Session`) portent l'état transverse. Tout asset est soit généré par un script versionné (`tools/art`, `tools/audio`, `tools/voice`), soit un fichier tiers sous licence commerciale consigné dans `CREDITS.md`.

**Tech Stack:** Godot 4.7.2 (GDScript), lanceur de tests maison `tests/run.gd`, Python 3 + Pillow (art), Python 3 stdlib `wave` (bruitages), Piper (voix, hors ligne).

**Spec:** `docs/superpowers/specs/2026-11-14-umbral-hollow-godot-act1-design.md`

**Découpage du jalon 2 de la spec.** La spec §11 met dans le jalon 2 la zone entière (20–25 salles), la Mère-Cierge, le Bâillon et la carte. C'est trop pour un seul plan. Ce plan (2A) livre tous les **systèmes** et une première tranche de huit salles ; le plan 2B livrera le reste des salles, la carte, la Mère-Cierge et le Bâillon, en ne faisant que du contenu sur ces systèmes.

## Global Constraints

- Godot 4.7.2, GDScript. Résolution interne 480×270, mise à l'échelle entière, tuiles de 16 px (§5).
- Tout asset tiers permet l'usage commercial ; sa licence, son auteur et son URL sont dans `CREDITS.md` (§5). **Aucune image générée par IA** (§4).
- Chaque sprite, voix, son et musique se remplace en changeant un fichier, sans toucher au code (§5, §8).
- Interdits (§3) : pas d'insectes, de « masques », d'« âme », de bancs, de fantôme à la mort, de nom contenant « creux ».
- Tout texte joueur passe par `i18n/text.csv` (colonne `fr`), une clé par réplique ; un fichier de voix porte le nom de sa clé (§8).
- La collision du joueur reste **10×14** et les constantes `Tuning.PHYS` / `Tuning.COMBAT` ne changent pas : la nervosité des contrôles est un anti-objectif (§4).
- Les ombres projetées ne sont solides que pour le joueur (couche 3) ; les ennemis ne les touchent pas (§6.2).
- Code et identifiants en anglais, texte joueur en français. Pas d'erreur avalée : dire ce qui a échoué et quoi faire.
- Tests : `tools/godot/godot --headless --path godot -s res://tests/run.gd` ; lancer `--import` après tout nouvel asset ou `class_name`. Commits sur `godot-milestone-2`, jamais `electron/main.js` ni `package-lock.json`.

## Review Focus

1. **Quitter ou planter pendant une sauvegarde** : un fichier `user://save_N.json` tronqué ou d'une version inconnue ne doit ni planter ni être écrasé en silence ; l'emplacement s'affiche « illisible » et le jeu continue. → test dans la Task 8.
2. **Aucun périphérique audio / fichier son manquant** : le jeu tourne (CI headless, casque débranché) ; un son absent produit une erreur nommant le fichier, pas un plantage. → test dans la Task 6.
3. **Passer la cinématique à n'importe quel instant**, y compris pendant un fondu ou une réplique : la voix se coupe, aucun sous-titre ne reste, le jeu démarre dans la bonne salle. → test dans la Task 11.
4. **Mourir pendant qu'un ennemi télégraphe ou qu'un projectile vole** : après réapparition, plus aucun projectile, plus aucun son en boucle, aucun ennemi figé en attaque. → test dans la Task 3.
5. **Marée qui monte sur le joueur / sur une ombre-plateforme** : le joueur ne reste jamais coincé sous l'eau sans issue, et une ombre immergée reste solide. → test dans la Task 5.

---

## Structure des fichiers

```
godot/
  i18n/text.csv                       # tout le texte joueur (T9)
  assets/sprites/                     # PNG générés (T1, T2, T4, T5)
  assets/audio/sfx/*.wav              # générés (T6)
  assets/audio/music/*.ogg            # tiers CC0 (T7)
  assets/audio/voice/<clé>.ogg        # Piper (T10)
  assets/fonts/                       # police pixel OFL (T9)
  scripts/core/audio.gd               # autoload Audio (T6)
  scripts/core/save_game.gd           # autoload SaveGame (T8) ; save_data.gd pur
  scripts/core/session.gd             # autoload Session : partie en cours (T8)
  scripts/enemies/enemy_brain.gd      # machine à états pure (T3)
  scripts/enemies/{wax_crawler,bell_monk,drowned,tallow_moth}.gd   (T4, T5)
  scripts/combat/{projectile,shockwave}.gd                          (T3, T4)
  scripts/world/{water,tide_bell,candle,stained_glass,sundial}.gd   (T5, T8)
  scripts/fx/{dust,afterimage,motes}.gd                             (T1, T2)
  scripts/ui/{title_menu,pause_menu,options_menu,subtitle}.gd       (T9)
  scripts/cinematic/{cinematic,puppet}.gd                           (T11)
  scenes/rooms/reliquary_01..08.tscn                                (T12)
tools/art/generate.py                 # étendu (T1, T2, T4, T5, T11)
tools/audio/generate_sfx.py           # (T6)
tools/voice/generate.sh               # (T10)
CREDITS.md                            # (T7, T9, T10)
```

---

### Task 1: Le joueur — nouvelle feuille de sprites et effets de mouvement

**Files:**
- Modify: `tools/art/generate.py` (joueur), `tools/art/test_generate.py`, `godot/assets/sprites/README.md`, `godot/scripts/player/player.gd`, `godot/scenes/player/player.tscn`
- Create: `godot/scripts/fx/dust.gd`, `godot/scripts/fx/afterimage.gd`, `godot/tests/test_player_fx.gd`

**Interfaces:**
- Consumes: `SpriteSheet.build(texture, frame: Vector2i, anims: Array) -> SpriteFrames` ; `Figure`, `player_pose`, `render_sheet` de `generate.py`.
- Produces: `player.png` en cadres **32×32** ; `Dust.spawn(parent: Node, at: Vector2, kind: StringName)` avec `kind` ∈ `&"land"`, `&"run"`, `&"jump"`, `&"dash"` ; `Afterimage.spawn(parent: Node, sprite: AnimatedSprite2D)`.

Table d'animations (ligne → nom, images, ips, boucle) : `idle` 6/6/oui · `run` 8/14/oui · `jump` 3/12/non · `fall` 3/10/oui · `land` 3/16/non · `attack_side` 5/20/non · `attack_up` 5/20/non · `attack_down` 5/20/non · `dash` 4/20/non · `hurt` 3/12/non · `heal` 6/8/oui · `steal` 4/12/non · `shadow_power` 4/14/non · `death` 8/10/non.

- [ ] **Step 1:** Tests Python : `player.png` fait 256×448 ; chaque cadre déclaré est non vide ; les pieds touchent la dernière ligne pour `idle`, `run`, `land` ; aucun pixel semi-transparent ; palette ⊂ `PALETTES["reliquary"]`. Lancer : FAIL.
- [ ] **Step 2:** Redessiner l'Ombre : silhouette d'environ 20 px de haut, cape longue à deux pans qui traîne et se soulève selon la vitesse, capuche à deux pointes, yeux `#bfefff`, lame courte. La cape a une pose par image (pas un décalage global). Les images d'attaque montrent anticipation (1), frappe (2), retour (2). Lancer : PASS ; ouvrir le PNG agrandi ×6 et vérifier à l'œil que chaque animation se lit.
- [ ] **Step 3:** Tests Godot `test_player_fx.gd` : atterrir après une chute joue `land` puis `idle` et crée un nœud `Dust` ; un dash crée au moins 3 `Afterimage` qui se libèrent en moins de 0,4 s ; voler joue `steal` ; `shadow_power` joue son animation ; aucun de ces effets n'a de `CollisionObject2D`. Lancer : FAIL.
- [ ] **Step 4:** Brancher la nouvelle table dans `player.gd` (le sprite garde son ancrage bas, la collision 10×14 ne bouge pas). `Dust` : `CPUParticles2D` à tir unique, couleur `#1b1726`, libéré à la fin. `Afterimage` : copie de l'image courante, teinte `#bfefff` à 50 %, fondu 0,25 s. Poussière de course toutes les 0,18 s au sol.
- [ ] **Step 5:** Suite complète : PASS (les tests de salle du jalon 1 ne doivent pas bouger). Mettre à jour le README des sprites. Commit `feat(art): 32px Shadow with 14 animations, dust and afterimages`.

### Task 2: Décor — tuiles variées et monde animé

**Files:**
- Modify: `tools/art/generate.py` (tuiles, props, fonds), `tools/art/test_generate.py`, `godot/assets/sprites/README.md`, `godot/scripts/world/room.gd`
- Create: `godot/scripts/fx/motes.gd`, `godot/tests/test_tiles.gd`

**Interfaces:**
- Consumes: `Room` (construction du `TileMapLayer` depuis `RoomLayout`).
- Produces: `tiles.png` = grille 16 px de **47 tuiles pleines** (jeu « blob » : tous les cas de voisinage à 8 voisins) + 4 variantes de surface + `one-way` ×3 (gauche, milieu, droite) + `hazard` ×2 images ; `Room.tile_variant(neighbours: int) -> Vector2i` (masque 8 bits → coordonnée d'atlas) ; `Motes` (nœud de poussière lumineuse ajouté par `Room` devant le fond).

- [ ] **Step 1:** Test Python : dimensions de `tiles.png`, chaque tuile se raccorde à ses voisines déclarées (bords identiques). Test Godot `test_tiles.gd` : `tile_variant` rend la tuile « intérieur » pour un masque plein, « dessus » quand seul le haut est vide, un coin quand haut et gauche sont vides ; une salle de test n'utilise aucune tuile hors atlas. FAIL.
- [ ] **Step 2:** Générer : pierre taillée avec joints, mousse et coulures de cire sur les surfaces, liseré ambre sur les arêtes exposées, intérieur presque noir. `Room` choisit la variante par voisinage et la variante de surface par hachage de la position (déterministe).
- [ ] **Step 3:** Animer le décor : la flamme des lanternes et lampes (`props.png` passe à 4 images pour `lantern` et `rail_lamp`, 8 ips) ; l'énergie des `LightSource` vacille de ±6 % (bruit lissé, la portée logique ne change pas — tester que `LightExposure` rend le même résultat sur 60 images) ; `Motes` ; rayons du fond médian qui respirent (modulation alpha 0,85–1,0 sur 4 s) ; quatrième couche de parallaxe `bg_reliquary_fog.png` qui dérive.
- [ ] **Step 4:** Suite complète : PASS. Capture sous `xvfb-run` de `sandbox_01` et `sandbox_04` à comparer à l'œil avec le jalon 1. Commit `feat(art): blob tileset, flickering lights, motes and fog`.

### Task 3: Des ennemis qui attaquent — cerveau et porte-lanterne

**Files:**
- Create: `godot/scripts/enemies/enemy_brain.gd`, `godot/scripts/combat/projectile.gd`, `godot/scenes/combat/projectile.tscn`, `godot/tests/test_enemy_brain.gd`, `godot/tests/test_enemy_attack.gd`
- Modify: `godot/scripts/enemies/enemy.gd`, `godot/scripts/enemies/lantern_bearer.gd`, `godot/scripts/core/tuning.gd`, `godot/scripts/world/game.gd`, `tools/art/generate.py` (porte-lanterne)

**Interfaces:**
- Consumes: `Enemy.take_hit`, `Enemy.stun`, `Player.hurt(damage: int, from_x: float)`, `Game` (rechargement de salle à la mort).
- Produces:
  - `EnemyBrain` (RefCounted) : `state: StringName` ∈ `patrol`, `notice`, `telegraph`, `attack`, `recover` ; `func configure(timings: Dictionary) -> void` (clés `notice_range`, `attack_range`, `notice_time`, `telegraph_time`, `attack_time`, `recover_time`) ; `func tick(delta: float, distance_to_player: float, sees_player: bool) -> void` ; `signal state_changed(state: StringName)` ; `func interrupt() -> void` (retour à `patrol`, utilisé par l'étourdissement).
  - `Enemy` : `var brain: EnemyBrain`, méthodes virtuelles `_attack_started()`, `_attack_tick(delta)`, `_telegraph_started()` ; `Enemy.sees(player: Player) -> bool` (distance + raycast sur la couche 1).
  - `Projectile` : `static func fire(parent: Node, from: Vector2, velocity: Vector2, gravity: float, damage: int) -> Projectile` ; groupe `&"projectile"` ; meurt au contact d'un mur, du joueur, ou après 4 s.
  - `Tuning.ENEMY` : table par mob (voir Task 4).

- [ ] **Step 1:** Tests purs `test_enemy_brain.gd` : sans joueur vu, reste `patrol` ; joueur vu dans `notice_range` → `notice` puis `telegraph` après `notice_time` ; `telegraph_time` écoulé → `attack` ; puis `recover`, puis `patrol` ; joueur perdu pendant `notice` → `patrol` ; jamais d'attaque sans télégraphe ; `interrupt()` depuis n'importe quel état → `patrol`. FAIL.
- [ ] **Step 2:** Écrire `EnemyBrain`. PASS.
- [ ] **Step 3:** Tests de scène `test_enemy_attack.gd` : un porte-lanterne à 60 px du joueur passe en `telegraph` (sa lumière grossit), puis donne un coup de lanterne : zone 28×20 devant lui, 1 dégât, recul ; le joueur qui dash à travers n'est pas touché (i-frames) ; le frapper pendant le télégraphe n'annule pas l'attaque, l'étourdir (flash) si ; un ennemi ne voit pas à travers un mur. **Review Focus 4 :** tuer le joueur pendant un télégraphe et avec un `Projectile` en vol → après réapparition, `get_nodes_in_group(&"projectile")` est vide et le porteur est en `patrol`. FAIL.
- [ ] **Step 4:** Brancher le cerveau dans `Enemy` (l'étourdissement appelle `brain.interrupt()`), écrire l'attaque du porte-lanterne (`notice_range` 96, `attack_range` 30, `notice_time` 0,25, `telegraph_time` 0,45, `attack_time` 0,2, `recover_time` 0,7). Feuille `lantern_bearer.png` : ajouter `notice` 2, `telegraph` 4, `attack` 4, `recover` 3, et passer `walk` à 8 images.
- [ ] **Step 5:** PASS ; vérifier que les tests de solution de `sandbox_05` passent encore (les porteurs de la galerie sont hors de portée d'attaque : sinon leur donner `notice_range` 0 par `@export`). Commit `feat(enemies): telegraphed attacks, enemy brain, lantern swing`.

### Task 4: Cierge-rampant et Moine-cloche

**Files:**
- Create: `godot/scripts/enemies/wax_crawler.gd`, `bell_monk.gd`, scènes `godot/scenes/enemies/{wax_crawler,bell_monk}.tscn`, `godot/scripts/combat/shockwave.gd`, `godot/scenes/combat/shockwave.tscn`, `godot/tests/test_mobs_ground.gd`
- Modify: `tools/art/generate.py`, `godot/assets/sprites/README.md`, `godot/scripts/player/player.gd` (pouvoirs volés), `godot/scripts/core/tuning.gd`

**Interfaces:**
- Consumes: `EnemyBrain`, `Projectile.fire`, `Enemy`, `StolenShadow` (3 utilisations, `power: StringName`).
- Produces: `Shockwave.spawn(parent: Node, at: Vector2, direction: int, speed: float, reach: float, damage: int, hurts_player: bool)` ; pouvoirs volés `&"wax_shot"` et `&"shockwave"` dans `Player`.

| Mob | PV | Attaque | Valeurs |
|---|---|---|---|
| Cierge-rampant (`wax_crawler`, cadre 32×24) | 2 | Crache une boule de cire en cloche ; laisse derrière lui une traînée de cire qui ralentit le joueur à 55 % pendant qu'il marche dessus (dure 4 s) | `notice_range` 120, `telegraph_time` 0,5, projectile vitesse (90, −170), gravité 520, 1 dégât |
| Moine-cloche (`bell_monk`, cadre 48×48) | 4 | Lève sa cloche puis frappe le sol : onde de choc des deux côtés, à sauter | `notice_range` 110, `telegraph_time` 0,7, onde 140 px/s sur 112 px, hauteur 10 px, 1 dégât ; `recover_time` 1,1 (fenêtre pour le frapper) |

Pouvoirs volés : `wax_shot` tire la même boule de cire (2 dégâts aux ennemis) ; `shockwave` frappe le sol si le joueur est au sol (onde des deux côtés, 2 dégâts, étourdit 0,5 s).

- [ ] **Step 1:** Tests : chaque mob télégraphe avant d'attaquer ; la boule de cire suit une cloche et blesse à l'impact ; la cire au sol ralentit puis disparaît ; l'onde de choc se saute (joueur en l'air non touché) et s'arrête à un mur ou au bord d'une plateforme ; chaque mob à 0 PV lâche une ombre du bon pouvoir ; chaque pouvoir volé blesse un ennemi et consomme une utilisation ; `shockwave` en l'air ne consomme rien. FAIL.
- [ ] **Step 2:** Feuilles de sprites (`walk`, `notice`, `telegraph`, `attack`, `recover`, `stunned`, `death`), silhouettes lisibles et distinctes : le cierge-rampant est bas et long, coiffé d'une flamme ; le moine est massif, capuchon et cloche tenue à deux mains. Aucun insecte (§3).
- [ ] **Step 3:** Écrire les mobs, `Shockwave`, les deux pouvoirs. PASS. Commit `feat(enemies): wax crawler and bell monk with stolen powers`.

### Task 5: Eau, marée, cierges, vitraux — puis Noyé et Phalène de suif

**Files:**
- Create: `godot/scripts/world/{water,tide_bell,candle,stained_glass}.gd` et leurs scènes sous `godot/scenes/world/`, `godot/scripts/enemies/{drowned,tallow_moth}.gd` et scènes, `godot/tests/test_zone_elements.gd`, `godot/tests/test_mobs_water_air.gd`
- Modify: `tools/art/generate.py`, `godot/scripts/player/player.gd`, `godot/scripts/core/tuning.gd`

**Interfaces:**
- Consumes: `LightSource` (rayon, cône, `enabled`, signal `changed`), `ShadowWorld.register_light`, `Interactable`, `Enemy`, `EnemyBrain`.
- Produces:
  - `Water` : `@export var levels: PackedFloat32Array` (hauteurs y de la surface), `var level_index: int`, `func cycle() -> void`, `func surface_y() -> float`, `func contains(point: Vector2) -> bool`. Le joueur immergé : gravité ×0,35, vitesse ×0,6, saut répétable (nage), pas de dégât, pas de dash.
  - `TideBell` : se frappe (`take_hit`), appelle `water.cycle()` ; la surface rejoint le nouveau niveau à 48 px/s.
  - `Candle` : `LightSource` de rayon 40 ; frappée, elle s'éteint ; `@export var relights_after := 0.0` (0 = jamais).
  - `StainedGlass` : `LightSource` en cône fixe, teintée, avec `@export var tint: Color`.
  - Pouvoirs volés `&"dive"` et `&"glide"`.

| Mob | PV | Attaque | Valeurs |
|---|---|---|---|
| Noyé (`drowned`, cadre 32×40) | 3 | Invisible sous l'eau (seuls deux yeux et des bulles) ; bondit en arc vers le joueur, retombe dans l'eau | `notice_range` 100, `telegraph_time` 0,6 (bulles), saut (±130, −260), 1 dégât ; vulnérable hors de l'eau et 0,8 s après l'amerrissage |
| Phalène de suif (`tallow_moth`, cadre 32×32) | 1 | Vole vers la lumière la plus proche et tourne autour ; fond en piqué sur le joueur s'il est éclairé | vitesse 55, piqué 190 px/s, `telegraph_time` 0,4, 1 dégât ; ignore un joueur dans le noir |

La phalène est un papillon de cire stylisé, sans pattes ni antennes d'insecte : une flamme ailée (§3). Pouvoirs : `dive` = plongeon vertical à 420 px/s qui traverse les plateformes à sens unique et les ennemis (2 dégâts, i-frames pendant la chute) ; `glide` = maintenir saut en l'air plafonne la chute à 40 px/s pendant 1,2 s.

- [ ] **Step 1:** Tests `test_zone_elements.gd` : frapper la cloche change le niveau ; nager fonctionne ; une chandelle frappée n'éclaire plus et son ombre disparaît ; `relights_after` la rallume ; un vitrail brûle le joueur dans son cône et pas dehors. **Review Focus 5 :** eau qui monte sur un joueur sous un plafond bas → il peut toujours regagner la surface ou une sortie (pas de noyade, pas de coincement) ; une ombre-plateforme sous l'eau reste solide et le joueur peut s'y tenir. FAIL.
- [ ] **Step 2:** Écrire les quatre éléments, avec leurs sprites (eau : surface animée 4 images, corps translucide `#1a2a3a` à 55 %, reflet des lumières ; cloche ; cierge 4 images + éteint ; vitrail). PASS.
- [ ] **Step 3:** Tests `test_mobs_water_air.gd` : le Noyé ne se frappe pas sous l'eau, se frappe en l'air ; il télégraphe par des bulles ; la phalène va vers la lumière, pique sur un joueur éclairé, ignore un joueur dans le noir, change de cible si la lumière s'éteint ; ombres volées du bon type ; `dive` traverse un sens unique ; `glide` ralentit la chute et s'arrête à 1,2 s. FAIL, puis écrire, PASS.
- [ ] **Step 4:** Commit `feat(zone): water tide, candles, stained glass, drowned and tallow moth`.

### Task 6: Bruitages

**Files:**
- Create: `tools/audio/generate_sfx.py`, `tools/audio/test_generate_sfx.py`, `godot/assets/audio/sfx/*.wav`, `godot/assets/audio/README.md`, `godot/scripts/core/audio.gd`, `godot/default_bus_layout.tres`, `godot/tests/test_audio.gd`
- Modify: `godot/project.godot` (autoload `Audio`), scripts émetteurs (joueur, ennemis, props, eau)

**Interfaces:**
- Produces: bus `Master` > `Music`, `SFX`, `Voice` ; `Audio.play_sfx(name: StringName, at: Variant = null, pitch_jitter: float = 0.06) -> void` (`at` = `Vector2` pour un son positionné, `null` pour l'interface) ; `Audio.set_bus_volume(bus: StringName, linear: float) -> void` ; `Audio.bus_volume(bus: StringName) -> float`. Un fichier `sfx/<name>.wav` par nom ; variantes `name_1..n` tirées au hasard si elles existent.

Liste (nom → caractère) : `step` ×3 feutré · `jump` souffle · `land` mat · `dash` déchirure d'air · `slash` ×3 lame · `hit` ×2 impact sec · `hurt` choc grave · `heal_loop`, `heal_done` · `burn_loop` grésillement · `steal` aspiration · `flash` éclat · `wax_shot`, `wax_splat` · `bell_strike` cloche grave · `shockwave` · `splash`, `swim` · `candle_out` · `lever`, `shutter`, `mirror_turn` · `lantern_pick`, `lantern_drop` · `enemy_notice` (un par mob : `notice_bearer`…), `enemy_die` · `death` · `sundial` · `ui_move`, `ui_ok`, `ui_back`.

- [ ] **Step 1:** Tests Python : chaque nom de la liste produit un WAV 44,1 kHz 16 bits mono de 0,05 à 2,5 s (boucles : début et fin à zéro, même pente) ; crête entre −6 et −1 dBFS ; deux exécutions donnent des fichiers identiques octet pour octet. FAIL.
- [ ] **Step 2:** Écrire le générateur avec la seule bibliothèque standard : oscillateurs (sinus, carré, triangle, bruit filtré), enveloppes ADSR, glissandos, filtre passe-bas à un pôle, réverbération par lignes à retard pour les cloches (partiels inharmoniques 1 · 2,0 · 2,76 · 5,4 · 8,93). Graine fixe par nom. PASS ; écouter chaque son et retoucher ceux qui sonnent « bip de test ».
- [ ] **Step 3:** Tests Godot `test_audio.gd` : `play_sfx(&"jump")` crée un lecteur sur le bus `SFX` et le libère à la fin ; `set_bus_volume(&"Music", 0.5)` se relit ; chaque nom de la liste a un fichier importé. **Review Focus 2 :** `play_sfx(&"does_not_exist")` émet une erreur qui nomme `sfx/does_not_exist.wav` et ne plante pas ; toute la suite passe avec `--audio-driver Dummy`. FAIL, puis écrire `Audio`, PASS.
- [ ] **Step 4:** Brancher les appels aux points d'émission (un appel par événement, pas par image ; les boucles `heal_loop`/`burn_loop` s'arrêtent à la mort et au changement de salle — test). Commit `feat(audio): generated sound effects and Audio autoload`.

### Task 7: Musique

**Files:**
- Create: `godot/assets/audio/music/*.ogg`, `CREDITS.md`, `godot/tests/test_music.gd`
- Modify: `godot/scripts/core/audio.gd`, `godot/scripts/world/room.gd`, `godot/assets/audio/README.md`

**Interfaces:**
- Consumes: `Audio` (Task 6).
- Produces: `Audio.play_music(track: StringName, fade: float = 1.5) -> void` (fondu croisé ; rejouer la piste en cours ne la relance pas) ; `Audio.stop_music(fade: float = 1.5) -> void` ; `Room` : `@export var music: StringName`. Pistes : `title`, `reliquary`, `reliquary_deep`, `danger`, `cinematic_opening`.

- [ ] **Step 1:** Choisir cinq pistes **CC0** sur OpenGameArt (filtre de licence CC0) ou dans les paquets musicaux CC0 d'itch.io. Critères : `title` lent et solennel (orgue, chœur ou cordes graves) ; `reliquary` ambiance sombre et mélodique qui tourne en boucle sans lassitude ; `reliquary_deep` plus dépouillée ; `danger` tendue et rythmée ; `cinematic_opening` narrative, 90 s ou plus. Pour chaque piste, ouvrir la page, lire la licence **sur la page elle-même**, et consigner dans `CREDITS.md` : titre, auteur, URL, licence, date de vérification. Une piste dont la licence n'est pas CC0 ou CC-BY explicite est écartée. Convertir en OGG Vorbis (q5) si besoin ; points de boucle déclarés dans le `.import`.
- [ ] **Step 2:** Tests `test_music.gd` : `play_music(&"reliquary")` puis `play_music(&"danger")` → deux lecteurs pendant le fondu, un seul après ; rejouer la même piste ne crée rien ; entrer dans une salle joue sa `music` ; chaque piste nommée a son fichier ; chaque fichier de `music/` a sa ligne dans `CREDITS.md`. FAIL, puis écrire, PASS.
- [ ] **Step 3:** Si le réseau ne permet pas de télécharger une piste, ne pas la remplacer par une musique générée : laisser la piste absente, le consigner dans le rapport, et le jeu joue l'ambiance (`reliquary_ambience`, drone + cloches lointaines, à générer dans `generate_sfx.py`) à la place. Commit `feat(audio): licensed music with crossfades`.

### Task 8: Sauvegarde et cadrans solaires

**Files:**
- Create: `godot/scripts/core/save_data.gd`, `save_game.gd`, `session.gd`, `godot/scripts/world/sundial.gd`, `godot/scenes/world/sundial.tscn`, `godot/tests/test_save.gd`, `godot/tests/test_sundial.gd`
- Modify: `godot/project.godot`, `godot/scripts/world/game.gd`, `godot/scripts/player/player.gd`, `tools/art/generate.py`

**Interfaces:**
- Produces:
  - `SaveData` (RefCounted, pur) : champs `version: int` (= 1), `room: String`, `sundial: String`, `max_health: int`, `wick_shards: int`, `memory_fragments: PackedStringArray`, `abilities: PackedStringArray`, `visited_rooms: PackedStringArray`, `play_seconds: float` ; `func to_dict() -> Dictionary` ; `static func from_dict(data: Dictionary) -> SaveData` (rend `null` et un message d'erreur si la version ou un champ manque).
  - `SaveGame` (autoload) : `const SLOTS := 3` ; `func write(slot: int, data: SaveData) -> Error` (écrit dans un fichier temporaire puis renomme) ; `func read(slot: int) -> SaveData` ; `func status(slot: int) -> StringName` ∈ `&"empty"`, `&"ok"`, `&"unreadable"` ; `func erase(slot: int) -> void`.
  - `Session` (autoload) : `var slot: int`, `var data: SaveData`, `func start_new(slot: int) -> void`, `func load_slot(slot: int) -> Error`, `func checkpoint(room: String, sundial: String) -> void`.
  - `Sundial` (`Interactable`) : interagir sauvegarde, rend toute la vie, fait réapparaître les mobs, joue `sundial` ; le cadran « s'allume à l'envers » (une ombre tourne sur le cadran).

- [ ] **Step 1:** Tests purs `test_save.gd` : aller-retour `to_dict`/`from_dict` de tous les champs ; écriture puis lecture d'un emplacement ; emplacement vide → `empty`. **Review Focus 1 :** un fichier tronqué, un JSON valide sans `version`, et une `version` 99 donnent `unreadable`, `read` rend `null`, le fichier n'est ni modifié ni supprimé ; `write` laisse l'ancien fichier intact si le renommage échoue (simulé par un chemin en lecture seule). FAIL, puis écrire, PASS.
- [ ] **Step 2:** Tests `test_sundial.gd` : interagir écrit l'emplacement de la session ; mourir ramène au dernier cadran (salle rechargée, vie pleine, obscurité 0, ombre volée perdue — §6.5) ; sans cadran activé, la mort recharge la salle courante comme au jalon 1 ; les mobs tués avant le cadran sont revenus après. FAIL, puis écrire, PASS.
- [ ] **Step 3:** Commit `feat(save): three slots, sundials, death returns to the last sundial`.

### Task 9: Texte, police, menus

**Files:**
- Create: `godot/i18n/text.csv`, `godot/assets/fonts/<police>.ttf` + licence, `godot/scripts/ui/{title_menu,pause_menu,options_menu}.gd`, scènes sous `godot/scenes/ui/`, `godot/scripts/core/settings.gd`, `godot/tests/test_menus.gd`, `godot/tests/test_text.gd`
- Modify: `godot/project.godot` (scène principale = titre, traductions, thème), `godot/scripts/ui/pause.gd` (remplacé par `pause_menu.gd`), `godot/scripts/ui/hud.gd`, `CREDITS.md`

**Interfaces:**
- Consumes: `SaveGame`, `Session`, `Audio`.
- Produces: `Settings` (autoload) : volumes des quatre bus, `fullscreen: bool`, `subtitles: bool`, persistés dans `user://settings.cfg`, appliqués au démarrage ; scène principale `res://scenes/ui/title_menu.tscn` ; clés de texte préfixées `menu.`, `hud.`, `cine.`.

- [ ] **Step 1:** Police : une police pixel sous **OFL** avec les accents français (é è ê à ç ù î ô œ « »). Candidat : *Pixelify Sans* (dépôt `google/fonts`, dossier `ofl/`). Vérifier le fichier `OFL.txt`, le copier à côté de la police, ligne dans `CREDITS.md`. Thème global : taille lisible en 480×270, sans lissage.
- [ ] **Step 2:** Tests `test_text.gd` : chaque clé utilisée par un `tr()` du projet existe dans le CSV ; aucune chaîne française en dur dans `scripts/` hors CSV (recherche de lettres accentuées et des mots « Pause », « Continuer »…) ; aucun mot interdit (§3) dans le CSV. FAIL.
- [ ] **Step 3:** Tests `test_menus.gd` : le titre s'ouvre au lancement et se navigue au clavier et à la manette (haut/bas, saut = valider, dash = retour) ; « Nouvelle partie » demande un emplacement, un emplacement occupé demande confirmation ; « Continuer » est grisé sans sauvegarde et un emplacement `unreadable` s'affiche « Sauvegarde illisible » sans être sélectionnable ; les options changent le volume du bus et se relisent après redémarrage simulé ; pause : Reprendre / Options / Retour au titre ; aucun menu ne laisse l'arbre en pause en sortant. FAIL.
- [ ] **Step 4:** Écrire. Écran titre : le fond du Reliquaire en parallaxe lente, le titre, la musique `title`, la sélection signalée par une petite flamme noire animée. Écran de mort : fondu au noir et « L'ombre se reforme… » (0,8 s) avant la réapparition. HUD : flammes noires animées pour la vie (pas des masques), jauge d'obscurité, ombre volée et ses charges. PASS. Commit `feat(ui): title, save slots, pause, options, translated text`.

### Task 10: Voix françaises

**Files:**
- Create: `tools/voice/generate.sh`, `tools/voice/voices.json`, `tools/voice/README.md`, `godot/assets/audio/voice/*.ogg`
- Modify: `CREDITS.md`, `.gitignore` (`tools/voice/piper/`, `tools/voice/models/`)

**Interfaces:**
- Consumes: `godot/i18n/text.csv` (clés `cine.*`, colonne `fr`, colonne `speaker`).
- Produces: `godot/assets/audio/voice/<clé>.ogg` pour chaque clé `cine.*` ; `voices.json` : par personnage (`montreur`, `baillon`, `mere_cierge`) → modèle Piper, vitesse, et chaîne de traitement (`pitch`, `lowpass`, `reverb`).

- [ ] **Step 1:** Recenser les voix françaises de Piper (`rhasspy/piper-voices`, `fr/fr_FR/*`). Pour chacune, lire son `MODEL_CARD` : jeu de données d'origine et licence. N'accepter que celles dont la licence autorise l'usage commercial ; consigner le résultat (acceptées **et** refusées, avec la raison) dans `tools/voice/README.md`, et les acceptées dans `CREDITS.md`.
- [ ] **Step 2:** S'il y a moins de trois voix acceptées, appliquer la décision du porteur (spec §8) : une ou deux voix, différenciées par traitement hors ligne. Montreur : grave, lent, légère réverbération de salle. Bâillon : très grave, étouffé (passe-bas 1,2 kHz), comme une bouche couverte. Mère-Cierge : plus aiguë, chevrotante (trémolo lent). S'il n'y en a **aucune**, s'arrêter et le signaler : la cinématique sortira sous-titrée sans voix, et la décision revient au porteur.
- [ ] **Step 3:** `generate.sh` : télécharge Piper et les modèles dans `tools/voice/` (ignorés par git, reprise possible), lit le CSV, produit un OGG par clé, saute les fichiers plus récents que leur ligne de texte, échoue avec un message si `ffmpeg` ou `sox` manque. Vérifier : chaque clé `cine.*` a son fichier, durée > 0,5 s, crête normalisée à −3 dBFS. Écouter les répliques ; corriger par l'orthographe phonétique dans une colonne `fr_voice` du CSV les mots mal prononcés (« Umbra », « Bâillon », « Lumen »).
- [ ] **Step 4:** Commit `feat(voice): Piper pipeline and Act 1 opening voices`.

### Task 11: Cinématique d'ouverture

**Files:**
- Create: `godot/scripts/cinematic/{cinematic,puppet,subtitle}.gd`, `godot/scenes/cinematic/{cinematic_player,opening}.tscn`, `godot/tests/test_cinematic.gd`
- Modify: `tools/art/generate.py` (marionnettes et décor de théâtre), `godot/i18n/text.csv`, `godot/scripts/ui/title_menu.gd`

**Interfaces:**
- Consumes: `Audio.play_music`, bus `Voice`, `Settings.subtitles`, `Session.start_new`.
- Produces: `Cinematic` : `func play() -> void`, `func skip() -> void`, `signal finished` ; une cinématique = un `AnimationPlayer` dont une piste d'appels déclenche `say(key: StringName)` ; `Puppet` = silhouette articulée (tête, torse, deux bras, tige de manipulation visible) animée par l'`AnimationPlayer` ; `Subtitle.show_line(key: StringName, seconds: float)`.

Texte de l'ouverture (clés `cine.opening.01` à `.10`, locuteur `montreur`) :

1. « Approchez. Le théâtre est petit, mais l'histoire est vieille. »
2. « Il y eut un dieu, autrefois. Umbra. On l'appelait la nuit, et l'on dormait dans ses bras. »
3. « Puis vint un roi qui ne voulait plus dormir. Ni vieillir. Ni mourir. »
4. « Avec cinq saints, il descendit jusqu'au dieu. Et il lui ouvrit la poitrine. »
5. « Le cœur d'Umbra, il le cloua dans le ciel. Depuis, à Lumen, le soleil ne se couche plus. »
6. « Le corps du dieu, lui, est resté en bas. Vide. Immense. On y a bâti des reliquaires, et l'on a oublié pourquoi. »
7. « Mille ans de plein jour. Mille ans sans une seule ombre qui ose s'allonger. »
8. « Mais ce matin, le soleil a tremblé. »
9. « Et une ombre, une seule, s'est décollée de son maître. »
10. « Va, petite. Descends. Il y a quelqu'un, en bas, qui t'attend depuis très longtemps. »

Mise en scène (environ 90 s) : cadre de théâtre et rideaux ; écran éclairé par derrière ; marionnettes d'Umbra (grande, cornue, douce), du Roi (couronne à rayons), des cinq saints (silhouettes distinctes, le Bâillon reconnaissable à sa bouche bandée) ; le cœur qui monte et devient soleil ; la ville de Lumen ; le soleil qui vacille ; une silhouette dont l'ombre se détache et tombe. Dernier plan : l'Ombre atterrit dans `reliquary_01`, la caméra de jeu prend le relais sans coupure.

- [ ] **Step 1:** Tests `test_cinematic.gd` : jouer l'ouverture affiche les dix sous-titres dans l'ordre, chacun avec sa voix sur le bus `Voice` ; `Settings.subtitles = false` les masque sans couper la voix ; à la fin, `finished` puis chargement de `reliquary_01` ; un fichier de voix manquant laisse le sous-titre affiché pour une durée calculée sur la longueur du texte. **Review Focus 3 :** `skip()` appelé à l'image 1, pendant une réplique et pendant le fondu final → voix arrêtée, aucun sous-titre visible, `finished` émis une seule fois, jeu dans `reliquary_01`, arbre non en pause. FAIL.
- [ ] **Step 2:** Générer les marionnettes et le décor ; écrire `Cinematic`, `Puppet`, `Subtitle` ; monter `opening.tscn`. Passer = maintenir saut ou pause 0,6 s, avec une jauge discrète. « Nouvelle partie » lance l'ouverture ; elle ne rejoue pas à « Continuer ».
- [ ] **Step 3:** PASS. Regarder la cinématique en entier sous `xvfb-run` (captures toutes les 5 s) : aucune marionnette hors cadre, texte lisible, pas de plan vide. Commit `feat(story): opening shadow-play cinematic with French voice`.

### Task 12: Huit salles du Reliquaire

**Files:**
- Create: `godot/scenes/rooms/reliquary_01..08.tscn`, `godot/tests/test_reliquary_rooms.gd`, `godot/tests/test_reliquary_solutions.gd`
- Modify: `godot/scripts/world/game.gd` (salle de départ), `godot/export_presets.cfg` (exclure `sandbox_*` du build)

**Interfaces:**
- Consumes: tout ce qui précède.

Chaque salle a **une structure différente** et une idée principale. Aucune n'exige le saut mural.

| Salle | Structure | Idée | Contenu |
|---|---|---|---|
| 01 Le Seuil | couloir court en pente, 1 écran | arrivée ; premier levier, premier pont d'ombre | cierges, 1 cadran solaire |
| 02 La Nef | **hall très large** (4 écrans), plafond haut, 3 niveaux de plateformes | carrefour : sorties vers 03, 04, 06 ; vitraux qui balaient le sol | 2 porte-lanternes, 1 cierge-rampant |
| 03 Le Puits des Cierges | **puits vertical** (3 écrans de haut), on monte | éteindre des cierges pour que l'ombre de la lampe du haut dessine un escalier | phalènes de suif |
| 04 La Galerie Noyée | **horizontale basse, inondée** | cloche de marée : baisser l'eau pour passer dessous, la monter pour atteindre le haut | 2 noyés, 1 éclat de mèche |
| 05 L'Ossuaire | **labyrinthe serré** de petites cellules, 2 écrans | lanterne portée : la poser au bon endroit pour ouvrir chaque cellule | cierge-rampants, traînées de cire |
| 06 Le Chœur | **arène fermée** d'un écran | les grilles se ferment, trois vagues de mobs ; s'ouvrent à la fin | moine-cloche + porteurs ; récompense : fragment de mémoire |
| 07 Le Déambulatoire | **boucle** : la salle revient sur elle-même par le haut | miroir à orienter depuis l'étage pour créer le pont du bas ; raccourci qui s'ouvre vers 02 | 1 moine-cloche |
| 08 La Crypte Basse | **descente** en zigzag, sombre, peu de lumière | repos : on s'y soigne ; cadran solaire ; porte scellée vers la suite (« À suivre » au plan 2B) | 1 cadran solaire |

- [ ] **Step 1:** Tests `test_reliquary_rooms.gd` : chaque salle se charge sans erreur ; chaque sortie mène à une scène et un point d'apparition existants, dans les deux sens ; aucun point d'apparition dans une tuile, une ombre ou une lumière ; chaque salle a sa `music` ; le graphe des salles est connexe depuis 01. FAIL.
- [ ] **Step 2:** Tests `test_reliquary_solutions.gd`, par entrées simulées comme au jalon 1 : un trajet 01 → 08 complet ; pour chaque idée du tableau, un test négatif prouvant qu'elle est nécessaire (sans éteindre les cierges, pas d'escalier en 03 ; sans la cloche, pas de passage en 04 ; etc.) ; l'arène de 06 se rouvre quand la dernière vague est vaincue et aussi après une mort en cours de combat ; aucun point de non-retour : depuis chaque salle on peut revenir à un cadran. FAIL.
- [ ] **Step 3:** Construire les salles. Rythme : alterner tension et calme (06 après 04–05, 08 après 07). Les lumières dangereuses sont toujours visibles avant d'être subies. PASS.
- [ ] **Step 4:** Captures `xvfb-run` de chaque salle ; vérifier à l'œil lisibilité et variété. Commit `feat(reliquary): eight rooms with distinct structures`.

### Task 13: Build, crédits, remise au porteur

**Files:**
- Modify: `README.md`, `CREDITS.md`, `godot/export_presets.cfg`, `tools/export.sh`

- [ ] **Step 1:** `CREDITS.md` complet : Godot Engine (MIT) et l'avis de licence de ses bibliothèques tierces (texte fourni par `Engine.get_license_text()` / écran de crédits), police, musiques, voix. Écran « Crédits » dans le menu titre qui affiche ce contenu.
- [ ] **Step 2:** `tools/export.sh` ; lancer `dist/linux/umbral-hollow.x86_64 --headless --quit-after 600` : code 0, aucune ligne `ERROR`. Suite Godot et tests Python : PASS.
- [ ] **Step 3:** README : section Godot mise à jour (nouveaux prérequis, pipelines art / audio / voix, tableau des contrôles régénéré). Commit `build: milestone 2A release and credits`.
- [ ] **Step 4:** Remettre le build au porteur avec la liste de ce qui reste pour le plan 2B.
