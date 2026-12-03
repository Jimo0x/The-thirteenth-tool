# The Thirteenth Toll — *Le Treizième Coup*

Action-plateforme 2D en pixel art, entre *metroidvania* et *roguevania*, fait avec Godot 4.7.

> Chaque nuit, à minuit, la cloche de Sainte-Vesprée sonne douze coups et la ville recommence la
> même soirée. Ysolde, la sonneuse, est la seule à s'en souvenir. Elle est aussi celle qui l'a voulu.

Le petit frère d'Ysolde, Aubin, s'est noyé dans le marais. Cette nuit-là, quelqu'un a sonné la
Veuve, la grande cloche que son père avait coulée avec le métal d'une relique volée, en refusant
que la nuit finisse. Depuis trois cents nuits, les habitants revivent ce soir-là. Usés, ils sont
devenus des **Redites**, figés dans un seul geste. Ysolde remonte la ville, du marais jusqu'au
beffroi, et recolle par fragments ce qui s'est vraiment passé.

## Ce qu'il y a dedans

- **Un monde d'un seul tenant.** 44 salles et 7 intérieurs : Douves, Marais d'Aubin, Cryptes,
  Ville basse, Château, Nef, Beffroi, et l'Autre Rive après la fin. Une Carte où l'on pose des
  repères. Chaque zone ne s'ouvre que quand la précédente est faite (des chaînes scellées disent
  ce qui manque).
- **Sept boss, de deux à trois phases.** Le Cocher, la Bête de Cierge, la Jument de Minuit, le
  Bailli, l'Ange du Vitrail, le Prieur Ailé, et le Clown de l'Autre Rive. Chaque boss vaincu
  laisse une capacité sur son corps : la lanterne (anneaux de lumière pour le harpon), l'élan, les
  griffes (saut mural), la chute lourde, les ailes (double saut). Des champions servent de
  mini-boss.
- **Un combat nerveux.** Cinq armes à cinq niveaux, deux en main, avec bascule en plein coup. Un
  harpon pour attraper et projeter. Parade, roulade, glissade, dash aérien, techniques spéciales.
  24 Gigans (charmes) à porter selon ses crans, et une rosace de 42 compétences.
- **La Fêlure.** Chaque Redite abattue rend Ysolde plus forte et plus froide. Une Redite assommée
  peut aussi être **délivrée** : elle se souvient un instant de qui elle était, puis s'endort pour
  de bon. Ce choix décide de l'une des trois fins.
- **Une histoire à reconstituer.** 14 Souvenirs posés là où les choses se sont passées. Le
  chapitre *Mémoire* du Livre les range dans l'ordre de la nuit et rappelle la prochaine étape.
  Quatre habitants lucides changent de discours selon ce qu'Ysolde est devenue, et donnent des
  quêtes. Une heure de la nuit sonne à l'entrée de chaque zone.
- **De quoi fouiller.** Coffres-reliquaires, jarres, faux murs, caches, et un taux de complétion
  (100 % + 12 % cachés).

## Jouer sur Windows

1. Ouvrir la page [Releases](https://github.com/Jimo0x/The-thirteenth-tool/releases) du dépôt.
2. Télécharger `the-thirteenth-toll.exe` dans la dernière version.
3. Double-cliquer dessus. Rien à installer : le jeu tient dans ce seul fichier.
4. Windows affiche « Windows a protégé votre ordinateur » parce que l'exe n'est pas signé :
   cliquer sur **Informations complémentaires**, puis **Exécuter quand même**.

Windows 10 ou 11, 64 bits. Manette Xbox, PlayStation ou Switch reconnue, sinon clavier. La langue
(français ou anglais) se choisit dans **Paramètres › Langue**. La partie est sauvegardée dans
`%APPDATA%\Godot\app_userdata\The Thirteenth Toll\`.

Sans passer par les Releases : installer [Godot 4.7.2](https://godotengine.org/download/archive/),
cloner le dépôt, ouvrir `godot/project.godot` dans Godot et appuyer sur F5.

## Jouer et développer sous Linux

Prérequis : Linux x86_64, `curl`, `unzip`, `python3`.

```bash
tools/fetch_godot.sh    # installe Godot 4.7.2 et les modèles d'export Linux et Windows (reprend si coupé)
tools/godot/godot --path godot                                   # jouer
tools/godot/godot --headless --path godot -s res://tests/run.gd  # tests (≈ 2200)
tools/export.sh         # builds Linux (dist/linux/) et Windows (dist/windows/*.exe)
tools/assets/fetch.sh   # retélécharge les assets libres (images, sons, musiques)
python3 tools/rooms/reach.py godot/scenes/rooms --single-jump    # chaque salle se traverse
```

La fenêtre s'ouvre au plus grand multiple de 480×270 qui tient sur l'écran. Les préférences sont
dans `user://settings.cfg` et la partie dans `user://save.cfg`. La conception de référence est
`docs/superpowers/specs/2026-11-26-le-treizieme-coup-design.md`.

Tous les assets tiers sont sous licence CC0 ou équivalente, utilisables commercialement. La liste
et les licences sont dans `CREDITS.md`, les sources dans `tools/assets/manifest.tsv`.

## Contrôles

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
| Ouvrir le Livre (armes, Gigans, compétences, techniques, bestiaire, quêtes, mémoire, carte) | Tab | Select | Select | Select | Select |
| Ouvrir la carte | M | Stick gauche (clic) | Stick gauche (clic) | Stick gauche (clic) | Stick gauche (clic) |
| Changer d'arme (en plein coup : enchaînement) | F / I | LB | L1 | L | Bouton d'épaule G |
| Pause | Échap | Menu | Options | + | Start |

Ce tableau est produit par
`tools/godot/godot --headless --path godot -s res://tools/print_controls.gd`.

## Le prototype d'origine

Le dossier `src/` garde le premier prototype, *Umbral Hollow* : une tranche jouable en HTML5
Canvas empaquetée avec Electron (`npm install && npm start`, tests : `npm test`). Il n'est plus
développé.

## License

MIT — see [LICENSE](LICENSE).
