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

---

## 8. Ajouts du 2026-11-26 (demande du porteur)

### 8.1 Arsenal — deux armes équipées, bascule instantanée

Ysolde porte **deux armes** à la fois (emplacements A et B, bouton **Changer d'arme**). Quatre
armes, chacune **améliorable sur 5 niveaux à la Forge** (contre du Bronze). À chaque niveau,
l'arme change d'apparence (couleur, taille, lueur et traînée de ses effets, icône) et gagne
une technique.

| Arme | Jeu | N1 | N2 | N3 | N4 | N5 |
|---|---|---|---|---|---|---|
| **Épée** (acier) | combo 3 coups | acier pâle | +dégâts, lame d'argent | le coup final lance une **lame d'air** | traînée de **flammes**, brûlure | **Glas** : le coup final sonne une onde de choc |
| **Lacot** (corde-fouet de sonneuse) | fouet longue portée ; **attrape** les ennemis ; s'accroche aux **anneaux** | chanvre | +portée, maillons de fer | **tire** l'ennemi vers soi | double coup de fouet | maillons de bronze : l'impact **étourdit** |
| **Arc** | tir, maintenir pour charger (flèche perçante) | bois | +dégâts | **3 flèches** en éventail | flèches **enflammées** | flèche chargée qui **explose** |
| **Gantelets** | 4 coups très rapides, courte portée | cuir | +vitesse | **uppercut** (bas+attaque au sol) qui projette | coups **électrisés** (rebondissent) | **frappe au sol** en l'air (bas+attaque) |

Aucun sprite d'arme n'existant pour l'arc, le Lacot et les gantelets, les armes sont des
**effets dessinés par le moteur** (traînées en polygones, cordes en lignes, flèches,
impacts), posés sur des bandes du héros **sans lame** (`tools/assets/bare_hero.py` efface
l'arc de lame des bandes d'attaque).

### 8.2 Parade, roulade, mort

- **Parade** (bouton dédié) : fenêtre de 0,18 s. Un coup ou un projectile paré est annulé,
  l'ennemi est **déséquilibré** 1,2 s, les projectiles sont **renvoyés**, et le coup suivant
  est une **riposte** à dégâts doublés. Ralenti bref, éclair, anneau de cloche.
- **Roulade** : le personnage ramassé **tourne sur lui-même** pendant la roulade.
- **Mort** : Ysolde s'effondre, puis se **consume en braises** (shader de dissolution).

### 8.3 Gigans — charmes

Les **Gigans** sont des charmes fondus dans le bronze de la Veuve. Chacun coûte 1 à 3
**crans** ; Ysolde a 3 crans au départ (jusqu'à 8 plus tard). On les équipe dans le menu
**Arsenal** (pause). Ils se trouvent dans les salles, sur les mini-boss et en récompense
de quêtes.

### 8.4 Bestiaire et boss (objectif du jeu complet)

- **Redites (mobs)** : chien de ronde, spectre, crâne de feu, goule brûlante, mage de la
  chapelle, ange déchu, chien des marais, épouvantail, sonneur pendu, gargouille…
  (≥ 12 types).
- **Mini-boss** (un ou deux par biome) : la Bête de Cierge (bête infernale), le Spectre
  Hurleur, le Démon Gardien, la Matrone des Douves…
- **Boss** : le Cocher (cheval cauchemar), le Sacristain (démon), le Prieur Ailé, plus un boss
  par nouveau biome.

### 8.5 Monde et quêtes

- **Grande carte** : 6 biomes principaux et des zones secrètes, chaque biome construit à
  partir de 10 à 20 salles faites à la main, avec une carte consultable.
- **Quêtes secondaires** données par les habitants du hub et des PNJ perdus dans la nuit :
  retrouver la poupée d'Aubin, sonner les quatre cloches mineures, nourrir le chien du
  fondeur, les dettes du sacristain… Chacune rapporte un Gigan, de la Cire ou un Souvenir.

### 8.6 Jalon R2 révisé — « L'Arsenal »

R2 = arsenal 4 armes × 5 niveaux, bascule, parade, roulade et mort animées, Gigans + menu
Arsenal, Bronze et Forge, spectre et crâne de feu, premier mini-boss (Bête de Cierge),
salles supplémentaires. Les boss, les quêtes, la carte et les nouveaux biomes suivent en
R3 et au-delà.

État au 2026-11-27 : R2 livré. Salles `crypte_01` (Forge, arc, autel, anneaux), `crypte_02`
(gouffre de pointes franchi au Lacot, spectres, crânes de feu, gantelets, autel) et `crypte_03`
(arène de la Bête de Cierge). Glyphes de salle : `*hgsBofamc` (voir `RoomLayout`). Reste à faire
en R3 : sauvegarde de l'Arsenal entre parties, autel qui ouvre un cran, son.

### 8.7 Ajouts du 2026-11-27

- **Titre anglais** : *The Thirteenth Toll* (nom de la fenêtre et de l'écran titre).
- **Écran titre** : Jouer, Paramètres (volumes musique/effets, couleur du menu parmi six,
  plein écran, revoir l'introduction), Crédits, Quitter. Préférences dans
  `user://settings.cfg` (autoload `Settings`). La couleur choisie teinte aussi la pause.
- **Introduction** au premier lancement : six tableaux qui racontent la ville, la Veuve,
  la noyade d'Aubin et la boucle sans dire qui a sonné (Ysolde l'ignore encore).
- **Enchaînements** : changer d'arme coupe le coup en cours ; chaque coup porté avec
  l'autre arme dans les 1,2 s ajoute +15 % de dégâts (jusqu'à 4 maillons), annoncé
  « Enchaînement ×N ». « Parade ! » et « Riposte ! » s'affichent au-dessus d'Ysolde.
- **Double saut** : un saut en l'air, deux ailes de lumière s'ouvrent et perdent des plumes.
- **Son** : autoload `Sound`, bus Music et Sfx ; musique par salle (`Room.music`).

### 8.8 Ajouts du 2026-11-27 (suite)

- **Cierges votifs** (glyphe `v`) : Haut pour se recueillir, PV pleins, partie sauvegardée
  (`user://save.cfg` : salle, Arsenal, boss vaincus). La mort ramène au dernier cierge
  allumé, ennemis de la salle remis en place. Au titre : Continuer / Nouvelle partie (la
  seconde demande confirmation avant d'effacer). Un boss vaincu est sauvegardé tout de suite.
- **Affichage** : taille de fenêtre auto (plus grand multiple de 480×270 qui tient sur
  l'écran) ou fixe ; « Pixels nets » (échelle entière) ou « Plein cadre » (fractionnaire).
- **Commandes** : toutes les actions se remappent au clavier et à la manette ; une touche
  prise à une autre action lui laisse l'ancienne, rien ne reste sans touche.
- **Introduction** : chaque tableau a son décor (ville de nuit, nef, vieille ville, château).
- **La ville basse** (`ville_01..03`, biome `town`, ville de nuit en parallaxe) : loups
  pâles (`w`) qui s'accroupissent puis bondissent ; **la Jument de Minuit** (`N`), jument du
  corbillard : se cabre, galope jusqu'au mur et s'y assomme (fenêtre pour frapper) ; sous
  50 % elle galope plus vite et le feu monte dans son sillage. Une herse (`G`) garde l'alcôve
  (cierge + autel de Gigan) et la sortie de la crypte jusqu'à la mort du boss.

### 8.9 La Fêlure et les Délivrés (2026-11-27, approfondissement de l'histoire)

**La Fêlure.** Quand Ysolde a sonné la Veuve contre l'heure, la cloche s'est fêlée — un trait
de bronze, fin comme un cheveu. La même fêlure court en elle : une veine de bronze qui monte de
la main droite, celle qui tenait la corde. Chaque Redite qu'elle abat la creuse un peu plus.
Le bronze dans le sang la rend plus forte (ses coups portent plus loin dans la chair), mais plus
froide : la gourde la réchauffe moins, et les rares habitants lucides commencent à avoir peur
d'elle. Personne ne le lui dit, mais tout le monde le voit : plus la Fêlure monte, plus elle
ressemble à la cloche.

**Délivrer.** Une Redite assommée n'est pas obligée de mourir. Ysolde peut poser la main sur
elle et fredonner le cantique de vêpres — celui qu'on chantait ce soir-là. Pendant un souffle,
la créature se souvient de qui elle était (« Je devais rentrer le linge… »), puis se couche et
s'endort, et ne se relève plus aux nuits suivantes. Délivrer ne rapporte pas de Bronze, mais la
Fêlure recule. C'est l'œuvre de miséricorde, au cœur du combat.

**Les quatre lucides.** Quatre habitants ont gardé une part de mémoire. Ils ne combattent pas ;
ils parlent, et ce qu'ils disent dépend de ce qu'Ysolde est devenue.

- **Gaspard Lourdel** (le barbu), compagnon fondeur de Bertrand. Il a coulé la Veuve avec lui
  et sait ce qu'on a jeté dans le bronze : **le Clou de Vesprée**, relique volée à la chapelle.
  Bourru, rongé par la culpabilité ; il tient la Forge de la crypte. Il ne parle franchement
  qu'à une Ysolde qui délivre plus qu'elle ne tue.
- **Héloïse Marne** (la femme), lavandière des douves. Elle a vu Aubin partir vers le marais ce
  soir-là, et ne l'a pas retenu. Elle croit qu'il allait pêcher ; elle finira par dire la vérité :
  il allait au beffroi chercher sa sœur, qui n'était pas rentrée. La culpabilité change de main.
- **Le Père Anselme** (le vieillard), curé de la chapelle brûlée. Le seul à comprendre le
  mécanisme : « Une cloche sonnée contre l'heure répond à celui qui la sonne. » Il devine qui a
  sonné, et le dit d'autant plus doucement que la Fêlure est basse.
- **Corentin Vasse** (l'homme au chapeau), le croque-mort, maître de la Jument de Minuit. Humour
  sec ; il compte. Chaque nuit il tient le registre : combien Ysolde en a couchés, combien elle en
  a délivrés. Il est la mémoire comptable de la Fêlure.

**Les fins, reliées.**
1. **Briser la Veuve** — Fêlure moyenne : la boucle cesse, la ville se réveille vieillie de trois
   cents ans, Aubin reste mort. Amère.
2. **Le treizième coup** — Fêlure basse et au moins douze Délivrés : Ysolde accepte la mort
   d'Aubin, sonne un coup qui n'existe pas, et l'aube se lève. Vraie fin.
3. **Rester** — Fêlure pleine : Ysolde devient la dernière Redite, la Sonneuse. Elle sonne pour
   l'éternité et les autres Redites, enfin, se reposent. Mélancolique.

**En jeu (2026-11-27).** `Arsenal.felure` (0..100, sauvegardée) : +3 par Redite abattue, +10 par
boss ; jusqu'à +40 % de dégâts et −40 % de soin à 100. Une Redite assommée affiche « Haut :
délivrer » : Haut l'endort pour de bon (−6 Fêlure, compte dans `Arsenal.delivered`). Les quatre
lucides (glyphe `n`) se parlent avec Haut ; leurs répliques suivent la Fêlure et les Délivrés.
Les fins attendent le beffroi.

### 8.10 Le Marais d'Aubin et les Souvenirs (2026-11-27)

- Une trappe dans le sol de douves_03 descend au **Marais d'Aubin** (pack Gothicvania Swamp,
  CC0) : un puits de boue et de racines (marais_01), puis le **ponton** où Aubin s'est noyé
  (marais_02), un cul-de-sac avec un sanctuaire. L'eau noire remplace les piques : elle blesse.
- **Souvenirs** (glyphe `e`) : une lueur pâle là où quelque chose s'est passé cette nuit-là.
  Haut pour se souvenir ; le texte, fixé par salle (`Souvenir.TEXTS`), s'affiche dans le cadre
  de dialogue. Le premier souvenir est gardé dans la sauvegarde, la lueur pâlit ensuite.
- **Le Cocher** (sprite « Demon » du pack Patreon, CC0) garde le ponton : le cocher du corbillard,
  arrivé trop tard la nuit d'Aubin. Ce n'est plus le cheval (c'est la Jument, en ville). Deux
  phases : lanternes de feu-follet lancées en éventail, souffle froid devant lui (la tête
  s'embrase d'abord), montée puis plongée là où se tenait Ysolde ; en phase II, pluie de lanternes
  et plongées doublées. Musiques : Heavy Boss Battle 2 et Hard Boss Battle 1 (MintoDog, CC0).

### 8.11 La Nef, l'Ange du Vitrail et les secrets (2026-11-27)

- Le plafond de chateau_03 (au-dessus de la corniche du Lacot) s'ouvre sur **la Nef** : nef_01
  (grande nef : fosses de piques, planches pourries `%` qui cèdent puis repoussent, anneaux,
  triforium), nef_02 (escalier des sonneurs, puits vertical) et nef_03 (la rosace, arène de
  **l'Ange du Vitrail**, deux phases : éventail de plumes, colonnes de lumière, plongée ;
  puis halo de plumes, vague de lumière, plongées doublées). La porte du beffroi, derrière
  elle, est scellée : la suite.
- **Chantre** (sorcier du pack Church) : lance des boules de feu en cloche, disparaît si on
  l'approche.
- **Récompenses cachées** : Cœur de bronze `l` (+10 PV), Griffes du sonneur `d` (saut mural,
  galerie piégée de nef_02). Caches derrière faux murs : nef_01, douves_02 (galerie haute),
  crypte_02 (au-dessus des anneaux), chateau_02 ; une cheminée de nef_02 ne s'ouvre qu'aux Griffes.

### 8.12 Rosace, champions, quêtes et heures de la nuit (2026-11-28)

Demande : une histoire liée d'un niveau à l'autre, des zones bien plus longues, des boss plus
endurants, un vrai arbre de compétences, une musique partout, un Livre, des menus et un HUD plus
beaux, une nuit lisible, des mini-boss et des quêtes secondaires.

- **Heures de la nuit.** Chaque zone est une heure de la nuit où Aubin s'est noyé, frappée par un
  cartouche à la première entrée (`WorldMap.ZONES`, `ZoneCard`) : Gouffre six heures, Douves
  sept, Marais huit, Cryptes neuf (la chapelle brûle), Ville basse dix, Château onze, Nef onze et
  demie, Beffroi minuit.
- **Rosace de compétences.** Six branches (Corps, Lame, Esprit, Garde, Pas, Miséricorde) de cinq
  compétences chacune : deux paliers, une fourche, une clef de voûte qui demande l'un ou l'autre
  côté de la fourche. Payée en Cire (délivrer +1, boss +5, cires votives).
- **Boss en trois phases**, vie relevée (720 à 920). Phase III du Cocher : le corbillard traverse
  le ponton en semant du feu-follet. Phase III de l'Ange : le Jugement, une marche de colonnes de
  lumière d'un bout de la nef à l'autre. Une musique par phase.
- **Champions** (glyphes `1`–`7`) : une Redite géante, nommée, qui garde un tronçon de zone. Sa
  barre s'affiche à l'approche ; à mi-vie elle enrage et frappe le sol d'une onde à sauter ; abattue
  pour de bon, elle laisse un Cœur, une Larme ou une Cire. Le Fossoyeur et le Limier (douves), la
  Fileuse (marais), le Brûlé de la Chapelle (catacombes), le Chien du Guet (ville), la Tête du
  Bailli (château), le Grand Chantre (nef).
- **Quêtes des habitants** (`Quests`, chapitre « Quêtes » du Livre) : l'écharpe d'Aubin et le
  chien qui n'a pas aboyé (Héloïse), celui qui chantait (Gaspard), les cloches muettes — trois
  battants (Anselme), le registre des morts et le Fossoyeur (Corentin). Objets de quête : glyphe `&`.
- **Zones allongées** : une grande salle (96 à 112 tuiles) avant chaque boss, deux dans les douves,
  générées par `tools/rooms/make_rooms.py` et vérifiées par `reach.py`.
- **Déplacements** : saut mural sans relique, rebord à hauteur de poitrine (Ysolde s'y hisse),
  bas en l'air pour plonger.
- **Lecture** : réglage « Luminosité » (cinq crans), HUD réduit et ciselé, Livre et Carte
  redessinés, titre doré au cadran des treize coups, pause en vitrail.

### 8.13 Le Livre des Gigans, la rosace complète, le Beffroi et les fins (2026-11-28)

- **Armes et Gigans se changent dans le Livre**, plus dans la pause. La pause n'est plus qu'un
  tableau (mains, Gigans portés, état de la nuit) avec « Reprendre » et « Retour au titre ».
- **Chapitre « Gigans »** du Livre, façon charmes : une grille de 24 médaillons (les non trouvés en
  pointillés), les crans en losanges, Saut pour porter / ôter. Douze nouveaux Gigans : Aimant,
  Gorgée vive, Chaîne, Chandelle, Lune creuse, Pardon, Plume, Épine, Écho, Ombre, Fonte, Tocsin.
  Ils viennent dans l'ordre de `Gigans.ALL` : autels, champions, boss, quêtes réglées. Chaque boss
  et chaque champion abattu donne aussi **un cran**.
- **La rosace** passe à 42 compétences : au-delà de la clé de voûte, chaque pétale se fourche une
  dernière fois au bord (Cœur de cloche / Source vive, Lame consacrée / Coup de grâce, Ardeur /
  Illumination, Rempart / Contre-coup, Vent arrière / Pied sûr, Grâce / Litanie).
- **Ysolde** respire au repos (les pieds restent plantés) et porte un liseré de lumière de cierge
  sur ses arêtes hautes ; ses couleurs ne changent pas.
- **Le Beffroi** : la porte scellée de cire noire, à gauche de nef_03, est une herse qui se lève
  quand l'Ange tombe. Elle mène à l'escalier (beffroi_01 : une tour de planches, un Cierge en haut,
  un souvenir) puis à la chambre des cloches (beffroi_02), où pend la Veuve.
- **Le Prieur Ailé** (glyphe `P`) : Bertrand Fondeur, sur le démon du pack Patreon recoloré en
  bronze. Phase I : pluie de bronze fondu, glas en anneau, piqué. Phase II : moules de bronze sous
  Ysolde et de part et d'autre. Phase III : les Douze Coups, douze glas qui font monter le bronze un
  pas plus loin à chaque fois, le douzième remplissant la chambre. Musiques : l'horloge du beffroi,
  puis deux thèmes de combat déjà présents (aucune nouvelle piste sans licence vérifiée).
- **Les fins** (`Ending`), offertes par la Veuve (glyphe `V`) une fois le Prieur abattu :
  **Briser la Veuve** toujours possible ; **Le treizième coup** demande une Fêlure au tiers au plus
  et douze Délivrés ; **Rester** n'apparaît qu'à Fêlure pleine. La fin choisie est racontée ligne
  à ligne sur fond noir, gardée dans la sauvegarde (`ending:id`), puis le titre revient.

### 8.14 Refuges, capacités, l'Autre Rive et la treizième heure (2026-11-28)

- **Corrections de jeu** : les planches ont leur propre couche à sens unique (`Planks`), les
  murs se dessinent par-dessus armes et effets (`Room.WALL_Z`), les pointes ne mordent que par
  leurs dents (`SPIKE_HEIGHT`), aucun coup ne traverse la pierre (`Player._in_sight`), la parade
  ne prend que les Redites et leurs projectiles, l'esquive laisse un court repos (`dodgeRest`),
  et les sorties restent scellées tant qu'une grille de boss est baissée.
- **Redites** : elles voient moins loin et pas à travers la pierre (`Enemy.spot_player`), ne
  tremblent plus face à Ysolde, évitent vide et pointes, sautent les marches ; chacune a son coup
  (le loup court, le squelette griffe, l'araignée bondit). À l'arrivée dans une salle, aucune
  Redite près d'Ysolde (`ARRIVAL_CLEAR`), un temps de calme pour les autres.
- **Capacités gagnées** : le double saut (Ailes de cire, le Cocher) et l'escalade des murs
  (Griffes du sonneur, la Jument) se gagnent sur les boss (`Game.ABILITIES`).
- **La Ville basse est un refuge** : pas de Redites dans ses rues, aucune autour d'un Cierge,
  d'un habitant ou d'une porte (`Game.HAVEN_RADIUS`). On entre dans l'auberge, la boutique et
  l'église (`Door`, intérieurs dans `scenes/interiors/`, hors de la Carte) ; Margot, Bastien et
  le père Anselme y tiennent comptoir (`Shop`). Les ressources s'achètent ou se cherchent, les
  Cierges votifs sont réduits et posés en lieu sûr, le Bronze tombe deux fois moins.
- **Champions** : à l'approche ils ferment leur arène de murs de lumière (`ArenaWall`) jusqu'à
  leur chute ; leur barre est encadrée comme celle d'un boss.
- **Boss** : courte cinématique d'entrée (caméra, rugissement), arène remodelée à chaque phase
  (planches déplacées en II, pointes contre les murs en III, `Room.reshape`). Après les deux
  premiers (Cocher, Bête infernale), les boss tirent leurs attaques au hasard
  (`Boss.random_patterns`) et ont plus de vie.
- **Les fins** sont des cinématiques (`Cinematic` : décors qui dérivent, bandes noires, Ysolde,
  la Veuve, la lanterne).
- **L'Autre Rive** (zone `rive`, « la treizième heure ») : une fois une fin racontée, le passeur
  du quai de la Ville basse (`Ferry`, glyphe `F`) y mène en barque. Débarcadère (Ombeline, qui
  donne deux quêtes), Foire aux Masques, Chapiteau du **Clown** (`Q`) : dès sa phase II il prend
  au hasard le visage d'un boss déjà vaincu, qui combat avec toutes ses attaques sur la vie du
  Clown, et le quitte au bout d'un temps ou à genoux. Sa chute raconte l'épilogue.
- **Complétion** (`Completion`, dans le Livre, page Quêtes) : 100 % pour Sainte-Vesprée ; 12 %
  cachés pour l'Autre Rive, qui n'apparaissent qu'une fois la nuit finie (jusqu'à 112 %).
- Un autel de Gigan vidé le reste (`altar:room:x:y`) ; la hache est à double tranchant.
