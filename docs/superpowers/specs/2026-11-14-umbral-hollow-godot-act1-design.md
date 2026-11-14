# Umbral Hollow — Portage Godot & Acte 1 (design)

Date : 2026-11-14 · Statut : en attente d'approbation

## 1. Intention

Umbral Hollow est aujourd'hui une tranche verticale en JS/Canvas + Electron
(1 zone, 2 ennemis, 1 boss). Le but est d'en faire **un jeu commercial publié**
(itch.io / Steam), refait dans **Godot 4**, avec une identité propre pour qu'on
ne puisse pas le qualifier de copie de Hollow Knight.

Le jeu complet compte 5 zones principales, 5 secondaires, 3 zones de défi,
environ 12 mini-boss, 6 boss et environ 25 types de mobs. **Ce premier cycle couvre
la fondation et l'Acte 1 complet.** Il sert à prouver que les mécaniques uniques
sont amusantes et que le pipeline de production fonctionne (sprites, cinématiques,
voix, export). Les actes suivants viendront chacun dans leur propre cycle.

Ordre de fabrication choisi par le porteur : **A — tranche verticale, puis zone
par zone.**

## 2. L'histoire (canon pour tout le jeu)

- **Lumen**, cité de surface, vit sous un soleil qui ne se couche jamais. Ce soleil
  est le **cœur arraché d'Umbra**, dieu de la nuit, tué il y a mille ans par le
  **Roi Soleil** et ses **cinq saints**. Le cadavre vidé du dieu est devenu le
  monde souterrain : l'**Umbral Hollow**. Chaque zone est un organe du dieu.
- **Le joueur est une Ombre** qui s'est décollée de son propriétaire au moment où
  le soleil a commencé à vaciller. Elle est muette.
- **Twist** (Acte 4, Archives) : l'Ombre est celle **du Roi**. Il l'a rejetée pour
  devenir immortel, car elle portait le souvenir du crime.
- **Le Montreur** : narrateur des cinématiques, un marionnettiste qu'on ne voit
  jamais. C'est en réalité le dernier souffle d'Umbra, qui manipule l'histoire pour
  renaître.
- **Trois fins** : rendre le cœur (nuit, le dieu renaît) / dévorer le cœur
  (devenir le nouveau tyran) / fin cachée, si tous les fragments de mémoire sont
  trouvés (fusion avec le Roi, qui redevient mortel et est jugé).
- **New Game+ « Nuit éternelle »** : la lumière ne blesse plus, mais les ennemis
  volent l'ombre du joueur.

Zones prévues (hors de ce cycle sauf la 1) : Reliquaire englouti (gorge) ·
Poumons de cendre · Forge vide (cœur) · Archives de l'Œil · Lit du Dieu.

## 3. Identité : ce qui le distingue

1. **Les ombres portées sont solides** pour le joueur (voir §6.2). C'est le cœur des
   énigmes et de la plateforme.
2. **La lumière blesse, l'obscurité soigne** (voir §6.3). Les boss se servent de
   la lumière comme d'une arme.
3. **Vol d'ombre** : un ennemi vaincu laisse son ombre, et l'absorber donne son
   attaque pour quelques utilisations (voir §6.4).
4. **Direction artistique « théâtre d'ombres en pixel art »** : personnages en
   silhouettes noires en pixel art avec un liseré coloré et des yeux lumineux ;
   décors en couches de parallaxe en pixel art, riches en couleur (dégradés,
   vitraux, brume, rayons). Les cinématiques sont des pièces de théâtre d'ombres
   jouées dans le moteur.
5. **Cadrans solaires éteints** comme points de sauvegarde (on les « rallume à
   l'envers »).

**Interdits de vocabulaire et de design** (anti-copie) : pas d'insectes, pas de
« masques » de vie, pas d'« âme », pas de bancs, pas de fantôme laissé à la mort,
pas de nom contenant « Hollow Knight » ou « creux » pour un personnage. Le boss de
la version JS (« Hollow Warden ») est donc renommé (§7.4).

## 4. Objectifs, non-objectifs, anti-objectifs

**Objectifs du cycle**
- Projet Godot 4 jouable de l'écran titre jusqu'à la fin de l'Acte 1 :
  45 à 60 minutes de jeu pour un premier passage, plus le contenu optionnel.
- Les trois mécaniques uniques implémentées et utilisées par le level design.
- Pipeline complet démontré : sprites générés par script, cinématique avec voix
  française et sous-titres, sauvegarde, options, exports Windows et Linux.
- Tests automatisés lancés en mode console.

**Non-objectifs (cycles suivants)**
- Actes 2 à 5, leurs boss et mobs, les fins, le New Game+.
- Intégration Steam (succès, cloud), localisation anglaise (on prépare seulement
  le terrain, §8).
- Musique définitive.

**Anti-objectifs** (échec même si « ça marche »)
- Le jeu ressemble à un clone de Hollow Knight (§3).
- Un seul asset sans droit d'usage commercial (image, voix, police, son).
- Des images générées par IA dans le jeu.
- Des ombres solides qui ne sont qu'un gadget : si le level design ne s'en sert
  pas vraiment, c'est raté.
- Une perte de la nervosité des contrôles de la version JS.

## 5. Contraintes

- **Moteur** : Godot 4, dernière version stable, en **GDScript**. Godot n'est pas
  installé sur la machine : le binaire et les modèles d'export sont téléchargés
  dans `tools/godot/` (ignoré par git).
- **Rendu** : résolution interne 480×270, mise à l'échelle entière, pixel snap,
  tuiles de 16 px. Repris de `src/config.js`.
- **Licences** : tout asset tiers doit permettre l'usage commercial. Sa licence
  est consignée dans `CREDITS.md`.
- **Remplaçabilité** : chaque sprite, voix et musique doit pouvoir être remplacé
  par le travail d'un artiste ou d'un comédien sans toucher au code (§8).
- **Plateformes** : Windows et Linux, clavier et manette.

## 6. Mécaniques

### 6.1 Déplacement et combat de base (portés depuis la version JS)

Les valeurs de départ sont celles de `src/config.js` (PHYS, COMBAT) : course,
saut à hauteur variable, coyote time, jump buffer, dash avec i-frames, glissade
murale, hit-stop, screen-shake, knockback. Le **saut mural est retiré du départ**
et devient le pouvoir gagné en battant le boss de l'Acte 1.

Attaque : latérale, vers le haut, vers le bas. L'attaque vers le bas en l'air fait
rebondir sur les ennemis et les pièges.

Vie : 5 points, affichés comme des **flammes noires** (pas des masques). Quatre
**éclats de mèche** donnent +1 point.

### 6.2 Ombres portées solides — le modèle de « l'écran »

Le niveau imite un théâtre d'ombres. Le fond de la salle est un écran. Un
**objet-ombre** (statue, grille, cage, chaîne…) placé entre une **source de
lumière** et l'écran projette sur l'écran une ombre qui est **l'objet agrandi à
partir de la position de la lumière** :

```
shadow_polygon = caster_polygon mis à l'échelle autour de light_position, facteur s
s = profondeur(lumière→écran) / profondeur(lumière→objet)
```

**Profondeur (choix de conception).** Chaque salle a un écran unique, plan à
`z = 0` couvrant tout le fond. Chaque lumière et chaque objet-ombre a un `z`
(> 0, éditable par instance, objet toujours entre écran et lumière :
`0 < z_objet < z_lumière`). Donc `s = z_lumière / (z_lumière − z_objet)`.
- Les lampes sur rail bougent en X/Y ; certaines sont sur un **rail de
  profondeur** (levier) qui change leur `z`, rendu visuellement par la taille et
  l'intensité de la lampe.
- La lanterne portée est à un `z` fixe global (`PLAYER_Z`, le plan de jeu) ;
  la poser la laisse à ce `z`.
- Un **miroir pivotant** ne réfléchit pas géométriquement : il agit comme une
  lumière secondaire placée sur le miroir (même `z`), avec un cône orienté selon
  son angle, active seulement si une lumière l'éclaire.

- Rapprocher la lumière de l'objet agrandit l'ombre ; la déplacer latéralement la
  fait glisser. C'est un calcul 2D simple, déterministe et testable.
- Les ombres projetées génèrent des collisions **solides pour le joueur
  uniquement** (couche physique dédiée). Les ennemis ne les touchent pas, sauf
  ceux qui sont explicitement des « créatures d'ombre ».
- Ce que le joueur peut manipuler : **lanternes portables** (ramasser/poser),
  **lampes sur rail** (leviers), **miroirs pivotants** (réorientent une lumière),
  **volets** (éteignent une source). Une ombre disparaît quand sa lumière s'éteint.
- Si une ombre apparaît ou s'agrandit sur le joueur, il est poussé vers la sortie
  la plus proche. Il ne doit jamais rester coincé (cas à tester).
- Le rendu visuel utilise PointLight2D et LightOccluder2D. La **collision est
  calculée par le modèle ci-dessus**, pas par le moteur d'éclairage, pour que le
  jeu reste déterministe.

### 6.3 Lumière et obscurité (remplace « âme et soin »)

- **Jauge d'obscurité** : 0 à 9. Elle se remplit en frappant des ennemis et,
  lentement, en restant dans le noir.
- **Soin** : maintenir bas, au sol, **uniquement dans une zone sombre**. Coûte 3,
  rend 1 point de vie en 0,6 s (valeurs de la version JS).
- **Zones éclairées** : chaque source définit une zone de lumière (rayon ou cône).
  Le joueur est « dans la lumière » s'il est dans cette zone **et** que le segment
  joueur→lumière n'est bloqué par aucun objet-ombre ni mur (occlusion dans le
  plan de jeu, une seule passe de raycast). Exception : le joueur **en contact
  avec une ombre projetée solide** (debout dessus ou collé à elle) est toujours
  dans le noir — il « se fond » dans l'ombre. Ainsi les ombres-plateformes du
  Bâillon sont aussi des abris. (Choix de conception.) En pleine lumière, la jauge se vide, puis le joueur perd 1 point de vie
  toutes les N secondes. Un indicateur visuel clair est obligatoire (silhouette qui
  fume).
- Les boss et certains mobs (porte-lanternes) créent des zones de lumière mobiles.

### 6.4 Vol d'ombre

- Un mob à 0 PV n'est pas tué : il est **étourdi 1,5 s**, son ombre se détache et
  flotte. Le **bouton Voler** (nouvelle action) l'absorbe. Sinon, l'ombre se
  dissipe et le mob meurt normalement.
- Le joueur porte **une seule ombre volée** à la fois, avec 3 utilisations, sur le
  **bouton Ombre**. En voler une nouvelle remplace l'ancienne.
- Chaque type de mob définit sa propre attaque volée (§7.2). Les boss et mini-boss
  ne sont pas volables dans ce cycle.

### 6.5 Mort et sauvegarde

- Mort : retour au dernier cadran solaire, jauge d'obscurité à 0 et ombre volée
  perdue. Rien d'autre n'est perdu.
- Cadran solaire : sauvegarde, vie pleine, réapparition des mobs.
- 3 emplacements de sauvegarde, en JSON dans `user://`.

## 7. Contenu de l'Acte 1

### 7.1 Zones

| Zone | Rôle | Taille indicative | Accès |
|---|---|---|---|
| **Le Reliquaire englouti** (gorge du dieu) | zone principale | 20 à 25 salles | départ |
| **Le Larynx** | zone secondaire | 8 à 10 salles | exige le saut mural |
| **La Course de l'Aube** | défi : traverser avant que la lumière ne remplisse la salle | 3 salles | depuis le Larynx |
| **La Glotte** | salles très difficiles de plateforme d'ombres | 4 à 5 salles | optionnelle, récompense : fragment de mémoire |

Éléments de zone du Reliquaire : **eau qui monte et descend** (cloches qui
déclenchent la marée), **cierges** (petites sources de lumière qu'on souffle en
les frappant), vitraux qui projettent des zones de lumière colorée.

La sortie vers l'Acte 2 (Poumons de cendre) existe, mais elle est scellée. Un
écran « À suivre » la clôt.

Collectables de l'Acte 1 : 3 cadrans solaires minimum, 4 éclats de mèche
(+1 PV), 3 fragments de mémoire (comptent pour la fin cachée).

### 7.2 Mobs (5)

| Mob | Comportement | Ombre volée |
|---|---|---|
| Cierge-rampant | rampe, laisse une traînée de cire | jet de cire (projectile en cloche) |
| Moine-cloche | lent, frappe le sol | onde de choc au sol |
| Noyé | caché dans l'eau, bondit | plongeon (dash vers le bas qui traverse) |
| Phalène de suif | vole, attirée par les lumières | vol plané court |
| Porte-lanterne | lumière mobile qui brûle le joueur | flash (étourdit les ennemis proches) |

### 7.3 Mini-boss

- **La Mère-Cierge** (obligatoire) : géante couverte de cierges qu'elle rallume ;
  l'arène s'éclaire. Il faut éteindre les cierges pour pouvoir la frapper
  et se soigner.
- **Le Sonneur** (optionnel, Larynx) : suspendu à une cloche géante ; chaque coup
  de cloche fait monter l'eau.

### 7.4 Boss : **Le Bâillon** (saint qui a fait taire le dieu)

C'est la refonte du « Hollow Warden » de la version JS. Il garde ses trois phases
et le rythme télégraphe → actif → récupération (lunge, slam avec onde de choc,
volée de projectiles). Il ajoute :
- une **lanterne dans sa poitrine** qui éclaire l'arène et rend le soin
  impossible ;
- des piliers que la lanterne fait projeter en ombres-plateformes (le modèle §6.2
  au service du combat) ;
- en phase 3, la lanterne se brise : l'arène tombe dans le noir, le Bâillon
  devient plus rapide mais le joueur peut se soigner.

Victoire : la porte s'ouvre et le joueur obtient le **saut mural**.

### 7.5 Cinématiques de l'Acte 1

1. **Ouverture** (environ 90 s) : le Montreur raconte le meurtre d'Umbra et le
   soleil qui vacille, puis l'Ombre se décolle.
2. **Après la Mère-Cierge** (environ 20 s) : premier souvenir fragmentaire.
3. **Après le Bâillon** (environ 45 s) : le Bâillon mourant parle du Roi ; teaser
   des Poumons de cendre.

Format : scène de théâtre d'ombres jouée dans le moteur (marionnettes
articulées animées par AnimationPlayer, écran éclairé, mouvements de caméra),
sous-titres en français, voix, possibilité de passer.

## 8. Production des assets

**Sprites (pixel art).** Ils visent la **qualité de sortie** (silhouettes
soignées, animations fluides, décors riches) — ce ne sont pas des placeholders —
tout en restant remplaçables par un artiste avant la sortie. Ils sont générés par des scripts versionnés dans
`tools/art/` (Python + Pillow), qui produisent des PNG et des feuilles de sprites.
Ces PNG sont commités. Chaque personnage a des animations nommées (`idle`, `run`,
`jump`, `fall`, `attack_side`, `attack_up`, `attack_down`, `dash`, `hurt`,
`death`…) avec des tailles de cadre fixes, documentées dans
`assets/sprites/README.md`. Remplacer un PNG par le travail d'un artiste suffit.

**Voix.** Synthèse par **Piper** avec des voix françaises dont la licence permet
l'usage commercial. Le builder vérifie chaque licence avant usage et la consigne
dans `CREDITS.md`. Une voix distincte par personnage parlant : Montreur, Bâillon,
Mère-Cierge. L'Ombre est muette. **S'il n'existe pas trois voix libres
convenables** (décision du porteur) : utiliser une ou deux voix libres et
différencier les personnages par traitement audio (hauteur, filtres,
réverbération), toujours hors ligne. Pas de moteur payant ni en ligne. Un script `tools/voice/` génère les fichiers OGG
depuis le fichier de texte.

**Texte.** Tout le texte joueur (dialogues, sous-titres, interface) est dans un
**CSV de traduction Godot** (`i18n/text.csv`, colonne `fr`), avec une clé par
réplique. Les fichiers de voix portent le même nom que la clé. Ajouter une langue
ou un comédien ne demande aucun changement de code.

**Sons et musique.** Les effets sonores sont générés par script (synthèse type
sfxr), de même que des ambiances par zone (drones, cloches) en attendant une vraie
musique. Les fichiers sont nommés pour être remplacés.

**Polices.** Uniquement des polices pixel sous licence OFL ou équivalente.

## 9. Interface et menus

Écran titre, 3 emplacements de sauvegarde, pause, carte des salles visitées
(avec cadrans et position), options (volumes général/musique/effets/voix,
plein écran, réassignation des touches clavier et manette, sous-titres
activés/désactivés), écran de mort, crédits.

## 10. Technique

- Projet Godot dans **`godot/`**, à la racine du dépôt. La version JS reste en
  place pendant le cycle comme référence. Sa suppression (`src/`, `electron/`,
  `index.html`, `package.json`, `test/`, `tools/*.mjs`) est la **dernière étape**
  du cycle, après accord du porteur.
- Une scène par salle ; transitions par les bords et les portes. Un autoload pour
  l'état de jeu, la sauvegarde, l'audio et les transitions.
- La logique pure (projection d'ombre, physique du joueur, machines à états des
  boss, sauvegarde) est séparée des nœuds pour être testable.
- **Tests** : un lanceur maison `godot --headless -s tests/run.gd`, sans
  dépendance. On y porte les équivalents des tests JS existants (aabb, player,
  combat, boss, intégration) et on ajoute des tests de projection d'ombre, de
  non-blocage du joueur et d'aller-retour de sauvegarde.
- **Exports** : presets Windows et Linux commités ; un script `tools/export.sh`
  produit les deux builds dans `dist/`.

## 11. Jalons et validations du porteur

1. **Jalon 1 — Bac à sable** : Godot installé, joueur porté (contrôles
   identiques à la version JS), les trois mécaniques (§6.2–6.4) dans 4–5 salles
   d'essai, un mob (Porte-lanterne), export Linux. **Le porteur joue et valide
   que les ombres solides sont amusantes avant la suite** ; sinon on revoit §6
   avant de construire 35–45 salles dessus. (Choix de conception.)
2. **Jalon 2 — Reliquaire** : zone principale, 5 mobs, Mère-Cierge, Bâillon,
   cadrans, carte, sauvegarde, cinématique d'ouverture avec voix.
3. **Jalon 3 — Acte 1 complet** : Larynx, Sonneur, Course de l'Aube, Glotte,
   cinématiques 2 et 3, menus et options complets, exports Windows + Linux.
4. **Clôture** : suppression de la version JS, après accord du porteur.

## 12. Laissé au builder

- Le découpage exact des salles et le level design, dans le respect du §7.
- L'équilibrage fin (vitesses de remplissage de la jauge, dégâts de lumière, PV
  des ennemis et des boss).
- Le choix précis des voix Piper (sous réserve de licence) et des polices.
- Les palettes de couleur par zone, dans le cadre du §3.4.
- La structure interne des scripts GDScript, dans le respect du §10.
