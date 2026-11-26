# R1 — « Nouvelle peau » — Implementation Plan

**Spec:** `docs/superpowers/specs/2026-11-26-le-treizieme-coup-design.md`

**Goal:** Ysolde court, saute, roule, s'accroupit, s'accroche et frappe dans des salles en tuiles
du château Gothicvania, avec parallaxe, lumière 2D, glow et particules. L'ancienne couche
lumière/ombre disparaît.

**Global constraints:** Godot 4.7.2 ; logique pure testée sans scène ; aucun asset sans licence
commerciale (`CREDITS.md`) ; tests verts à chaque commit ; ne jamais committer
`electron/main.js` ni `package-lock.json`.

## Task 1 — Pipeline d'assets
- `tools/assets/fetch.sh` : télécharge les archives CC0 depuis OpenGameArt dans un dossier
  temporaire, copie les PNG retenus dans `godot/assets/gothicvania/<pack>/`.
- `CREDITS.md` : pack, auteur (Ansimuz), licence CC0, URL.
- Test : chaque fichier listé par `fetch.sh` existe dans le dépôt.

## Task 2 — Nettoyage
- Supprimer `scripts/light`, `scripts/props`, `scenes/props`, `combat/{shadow_wisp,stolen_shadow,flash_ring}`,
  `player/darkness_gauge`, `scenes/rooms/sandbox_*`, les PNG procéduraux, `tools/art`, et leurs tests.
- Retirer les actions `steal` / `shadow_power` ; ajouter `echo` (R3) plus tard.

## Task 3 — Ysolde
- Une table d'animations (texture, nombre d'images, ips, boucle) ; une texture par animation,
  ancrage bas-centre.
- Corps 12×30 ; `PHYS` mis à l'échelle ; dash → roulade (i-frames, corps abaissé) ;
  accroupi + attaque accroupie ; attaque sautée ; combo en 3 coups au sol.
- Tests : motor (roulade, accroupi), table d'animations valide, ancrage.

## Task 4 — Salles du château
- `Room` : choix de tuile selon les voisins (dessus libre → tuile de surface, sinon remplissage,
  bords gauche/droit), atlas par biome.
- Parallaxe du fond du château ; `CanvasModulate`, `PointLight2D` sur torches ; glow HDR 2D ;
  particules (poussière, braises).
- Trois salles de démonstration enchaînées.

## Task 5 — Ennemi de test
- `Enemy` adapté : chien de ronde (patrouille, charge télégraphiée), flash blanc à l'impact.
