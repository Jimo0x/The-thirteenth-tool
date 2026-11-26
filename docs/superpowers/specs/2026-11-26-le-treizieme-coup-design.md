# Le Treizième Coup — refonte complète (design)

Date : 2026-11-26 · Remplace : `2026-11-14-umbral-hollow-godot-act1-design.md` (histoire,
mécaniques de lumière/ombre et direction « théâtre d'ombres » abandonnées).

Ce document est le brief de référence : toute tâche future doit pouvoir s'y rattacher.

---

## 1. Pitch

> **Chaque nuit, à minuit, la cloche de Sainte-Vesprée sonne douze coups et la ville
> recommence la même soirée. Tu es la seule à t'en souvenir. Tu es aussi celle qui l'a
> voulu.**

Action-plateforme 2D **roguevania** (structure de *Dead Cells*, narration qui progresse
de mort en mort comme *Hadès*, acrobatie et pression du temps de *Prince of Persia*).
Une partie = une nuit. On grimpe du marais jusqu'au beffroi avant le douzième coup.

## 2. Histoire (canon)

**Sainte-Vesprée** est une ville-cathédrale perchée sur une falaise au-dessus d'un
marais. Sa grande cloche, **la Veuve**, a été fondue par **Bertrand Fondeur** et sa fille
**Ysolde**, la sonneuse — la protagoniste (l'épéiste à cape rouge des sprites).

- **Le soir d'origine** : Aubin, le petit frère d'Ysolde, se noie dans le marais. Cette nuit-là,
  folle de douleur, Ysolde sonne la Veuve en refusant que la nuit finisse. Le bronze de la
  cloche contient le métal d'une relique volée par le fondeur : **le vœu est exaucé**. La
  nuit recommence, encore et encore. Trois cents nuits ont passé.
- **Les Redites** : les habitants revivent la même soirée sans le savoir. À force, la
  répétition les use : ils deviennent des **Redites**, des créatures réduites à un seul
  geste répété (chiens qui courent toujours la même ronde, spectres qui hurlent la même
  phrase, crânes qui brûlent comme le soir de l'incendie de la chapelle). Ce sont les
  ennemis. Ils ne sont pas « maléfiques » : ils sont coincés.
- **Ysolde se souvient** de chaque boucle parce qu'elle tenait la corde au premier coup.
  Elle croit chercher à **briser la cloche** pour libérer la ville. Elle ne se rappelle pas
  qu'elle a elle-même provoqué la boucle : ce souvenir lui revient par fragments.
- **Les boss** sont des habitants plus forts que les autres, figés dans leur deuil :
  - **Le Cocher** (cheval cauchemar, marais) : il revient toujours chercher Aubin, trop tard.
  - **La Bête de Cierge** (bête infernale, chapelle) : le sacristain qui a laissé brûler la chapelle.
  - **Le Prieur Ailé** (démon, beffroi) : Bertrand Fondeur, le père. Il protège la cloche,
    car il sait ce qu'elle a coûté. C'est lui qui a volé la relique.
- **Le hub — le Pied du Beffroi**, au crépuscule : Ysolde y revient à chaque mort (la boucle
  la ramène à 18 h). Quatre habitants (sprites de la ville) commencent à **se souvenir**
  quand elle leur rapporte des **Souvenirs** trouvés pendant la nuit. Chaque souvenir rendu
  débloque une scène de dialogue et un bonus permanent. C'est la progression narrative.
- **Fins** :
  1. **Briser la Veuve** : la boucle cesse, mais Aubin reste mort et la ville se réveille
     vieillie de trois cents ans. Fin amère.
  2. **Sonner le treizième coup** (exige les 12 Souvenirs) : Ysolde accepte la mort d'Aubin ;
     le treizième coup, qui n'existe pas, termine la nuit. L'aube se lève. Vraie fin.
  3. **Rester** (fin cachée) : Ysolde prend la place de son père dans le beffroi et sonne
     pour l'éternité. Les Redites deviennent paisibles. Mélancolique.

**Thème** : le deuil qui refuse de finir. Ton grave, jamais grimaçant ; humour sec
possible chez les PNJ du hub.

## 3. Mécaniques

### 3.1 Déplacement (on garde la nervosité)

On garde `PlayerMotor` : coyote time, jump buffer, saut à hauteur variable, glissade
et saut mural. Le **dash devient une roulade** (i-frames, passe sous les ennemis).
Nouveautés : **accroche aux rebords** (sprite `jump-climb`), **accroupi** et **attaque
accroupie**, **attaque sautée**. Toutes les constantes sont mises à l'échelle du nouveau
personnage (environ 40 px de haut au lieu de 20).

### 3.2 Combat

- **Combo d'épée en trois coups** (le 3e repousse) ; annulable dans la roulade.
- **Attaque sautée** et **attaque basse** (accroupi).
- Ennemis : télégraphe lisible → actif → récupération. **Flash blanc**, **hit-stop**,
  **tremblement d'écran**, **chiffres de dégâts** discrets.
- **Parade** (plus tard) : appuyer sur Écho au moment d'un impact.

### 3.3 L'Écho — mécanique signature

Ysolde peut **sonner son propre écho** : un double fantomatique apparaît là où elle était
**2,5 secondes plus tôt** et rejoue exactement ses mouvements et ses attaques de ces 2,5 s.

- L'écho **inflige des dégâts** (la moitié), **appuie sur les dalles**, **attire l'aggro**.
- Il coûte une **charge de Résonance** (3 charges max, rechargées en frappant les ennemis).
- Combats : frapper puis sonner l'écho = double combo ; esquiver un coup puis lancer l'écho
  sur la position où l'ennemi s'est engagé.
- Énigmes de salles : dalle qui ouvre une grille le temps que l'écho reste dessus, levier
  à frapper pendant que l'on franchit la grille, etc.
- C'est déterministe : un tampon circulaire d'états joueur (position, animation, frame,
  attaque active) échantillonné à chaque `_physics_process`. Testable sans scène.

### 3.4 Les coups de cloche — l'horloge de la nuit

Une partie commence à 18 h. **La Veuve sonne toutes les 4 minutes de jeu** (réglable).
À chaque coup : la musique monte d'un cran, les Redites gagnent un trait (vitesse,
projectile en plus…) et certaines **Portes du Couchant** (salles bonus) se ferment.
Au **douzième coup**, la nuit recommence : retour au hub, comme une mort. Le compteur est
visible en permanence (cadran en haut à droite). Aller vite paie, mais 48 minutes suffisent
largement pour une partie complète : c'est une pression, pas une punition.

### 3.5 Structure d'une partie (roguevania)

- Biomes dans un ordre fixe, avec un embranchement à partir du 2e biome.
- Chaque biome est **assemblé à partir d'une réserve de salles faites à la main** (6 à 10
  par biome) : entrée → 3 à 5 salles tirées au sort → salle de sortie (ou boss). Graine
  affichée, reproductible.
- Monnaie de partie : **Bronze** (lâché par les Redites), dépensé chez la marchande de la
  nuit (armes, soins). Perdu à la mort.
- Méta-progression : **Souvenirs** (12, lâchés par les boss et les élites), rapportés au
  hub ; **Cire** (rare, gardée à la mort) pour les déblocages permanents chez le Fondeur
  (nouvelles armes dans la réserve, 4e charge de Résonance, fiole de soin en plus…).
- Soin : **fioles d'eau bénite** (2 par partie au départ), à boire, comme les flasques de
  Dead Cells.

### 3.6 Biomes (un par pack d'assets)

| # | Biome | Pack (CC0) | Redites | Boss |
|---|---|---|---|---|
| 1 | **Les Douves du Château** (départ) | Old Dark Castle interior | Chien de ronde, Spectre | — |
| 2 | **Le Marais d'Aubin** | Gothicvania Swamp | Chien, crâne de feu | **Le Cocher** |
| 3a | **Le Bourg** | Gothicvania Town, Night Town | Spectre, goule brûlante | — |
| 3b | **Le Cimetière** | Gothicvania Cemetery | Spectre, chien | — |
| 4 | **La Chapelle** | Gothicvania Church | Ange, mage, goule | **La Bête de Cierge** |
| 5 | **Les Falaises** | Magic Cliffs | Crâne de feu | — |
| 6 | **Le Beffroi** | Gothic Castle, Gothic Horror | tous | **Le Prieur Ailé** |

## 4. Direction artistique

**Cible** : la lisibilité et l'éclat de *Dead Cells*, les silhouettes nettes de *Prince
of Persia*, les couleurs saturées sur fond sombre de *Hadès*.

- **Assets** : packs **Gothicvania** d'Ansimuz (OpenGameArt, **CC0**), pixel art soigné
  et cohérent : héros à cape rouge, ennemis animés, tilesets, parallaxes, effets de
  magie. Licences et URL dans `CREDITS.md`. Aucune image générée par IA.
- **Récupération reproductible** : `tools/assets/fetch.sh` télécharge les archives depuis
  OpenGameArt et copie seulement les fichiers utilisés dans `godot/assets/gothicvania/`.
  Les PNG retenus sont versionnés (un clone joue sans réseau).
- **Ce qui fait le rendu « Dead Cells »** au-dessus des sprites :
  - **Lumière 2D** : `CanvasModulate` sombre par biome + `PointLight2D` sur torches,
    lanternes, vitraux, projectiles et l'écho ; ombres douces activées sur les tuiles.
  - **Glow HDR 2D** (`WorldEnvironment`, `rendering/viewport/hdr_2d`) : les yeux, flammes,
    lames et l'écho débordent légèrement.
  - **Particules** par biome : braises, brume au sol, lucioles, pluie, poussière de pierre.
  - **Feel** : hit-stop, tremblement d'écran, flash blanc, traînées sur la roulade,
    poussière au sol, ralenti bref au coup final.
  - **Palette** : chaque biome a une teinte dominante (vert-de-gris pour les douves, vert
    sale pour le marais, ambre pour le bourg, bleu froid pour le cimetière, or et rouge
    pour la chapelle, bleu nuit pour les falaises, pourpre pour le beffroi). Le **rouge de
    la cape** d'Ysolde est la seule couleur qui ne change jamais : elle se lit partout.
- **Rendu** : 480×270, mise à l'échelle entière, tuiles de 16 px (comme les packs).
- **UI** : police pixel OFL, cadran de cloche, charges de Résonance en petites cloches,
  fioles, compteur de Bronze. Pas de cœurs ni de masques : une barre de vie rouge sang.

## 5. Contraintes

- Godot **4.7.2**, GDScript, binaire dans `tools/godot/`. Tests headless :
  `tools/godot/godot --headless --path godot -s res://tests/run.gd`.
- Logique pure en `RefCounted` testée sans scène ; nœuds fins autour (inchangé).
- Tout asset tiers permet l'usage commercial ; licence, auteur et URL dans `CREDITS.md`.
- Remplaçabilité : chaque sprite est référencé à un seul endroit (une table d'animations
  par personnage), un artiste peut le remplacer sans toucher la logique.
- Windows et Linux, clavier et manette.
- Code et identifiants en anglais, texte joueur en français (`i18n/text.csv` plus tard).

## 6. Ce qu'on jette

Toute la couche lumière/ombre (`scripts/light`, `scripts/props`, `combat/shadow_wisp`,
`combat/stolen_shadow`, `combat/flash_ring`, `player/darkness_gauge`), les salles
`sandbox_*`, les sprites procéduraux et `tools/art/`. L'ancienne version JS (`src/`) reste
en l'état jusqu'à ce que la refonte la dépasse.

## 7. Jalons

| Jalon | Contenu | Critère de fin |
|---|---|---|
| **R1 — Nouvelle peau** | pipeline d'assets, nettoyage, Ysolde (toutes ses animations), salles du biome 1 en tuiles du château, parallaxe, lumière, glow, particules | on court, saute, roule, frappe dans une salle qui ressemble à la cible |
| **R2 — Le combat** | combo, Redites (chien, spectre, crâne de feu) avec télégraphes, vie, fioles, mort → hub | une salle de combat difficile et juste |
| **R3 — L'Écho** | tampon d'états, écho jouable, dalles et grilles, charges | trois salles d'énigme + l'écho utile en combat |
| **R4 — La nuit** | horloge des coups, assemblage de biome par graine, Bronze, transitions de biome | une partie de 2 biomes de bout en bout |
| **R5 — Le Cocher** | boss du marais, 3 phases | boss juste, télégraphié |
| **R6 — Le hub** | PNJ, dialogues, Souvenirs, Cire, déblocages, sauvegarde | la boucle Hadès fonctionne |
| **R7+** | biomes 3 à 6, boss restants, fins, audio, menus, options, exports | jeu complet |

Le plan détaillé de R1 est `docs/superpowers/plans/2026-11-26-r1-nouvelle-peau.md`.
