<p align="center"><img src="assets/marque/logo.png" alt="Turbo Toupie" width="640"></p>

Un jeu de karts en jouets : 19 circuits et 3 arènes, 8 pilotes avec chacun son coup spécial, 4 coupes, de la bagarre, des dérapages, des turbos et des objets farfelus.
Il se joue sur l'écran d'un PC, dans un casque VR branché au PC, ou directement sur un Meta Quest 3.

![Menu](docs/accueil.jpg)

## Télécharger

Tout est sur la page [**dernier**](../../releases/tag/dernier).

| Pour jouer sur | Fichier | Comment faire |
|---|---|---|
| PC, sur l'écran | `TurboToupie_PC.zip` | Dézippe, lance `TurboToupie.exe` |
| PC avec un casque VR | `TurboToupie_PC_VR.zip` | Allume le casque et SteamVR ou Meta Quest Link, puis lance `TurboToupie_VR.exe` |
| Meta Quest 3, sans PC | `TurboToupie_Quest3.apk` | Installe-le avec SideQuest (mode développeur activé) |

- Windows peut afficher un avertissement au premier lancement, car le jeu n'est pas signé : « Informations complémentaires », puis « Exécuter quand même ».
- Sur Quest, désinstalle l'ancienne version avant d'en installer une nouvelle.

## Commandes

| | Clavier | Manette | Casque VR |
|---|---|---|---|
| Tourner | Flèches, ou Q et D | Stick gauche | Stick, ou volant à deux mains (Options) |
| Accélérer | Flèche du haut, ou Z | Gâchette droite | Gâchette droite |
| Freiner, puis reculer | Flèche du bas, ou S | Gâchette gauche | Gâchette gauche |
| Déraper | Garder Espace | Garder A | Garder la poignée droite |
| Objet | E | Y | Poignée gauche, ou X |
| Coup d'épaule | F | X | Y |
| Coup spécial | R | RB | A |
| Klaxon | H | Clic du stick gauche | Clic du stick gauche |
| Changer de vue | V | Select | Bouton B |
| Pause | Échap | Start | Bouton menu |

Tiens un dérapage puis relâche : les étincelles donnent un mini-turbo. Pour un kart qui avance tout seul : Options, ACCÉLÉRATEUR : AUTOMATIQUE.

## Modes de jeu

- **Grand Prix** : quatre coupes. La Coupe de la Folie enchaîne une descente sans tours, une piste de bobsleigh, un pont qui s'écroule au dernier tour, un tuyau dont on fait tout le tour et un grand huit avec deux loopings.
- **Course libre** : tours, rivaux, vitesse, objets, circuit miroir, et l'élimination, où le dernier sort toutes les 15 secondes.
- **Bagarre** : chacun pour soi, rouges contre bleus, ou « vole la couronne ». Une des trois arènes est pleine de pièges.
- **Contre la montre** : seul en piste, contre le fantôme de ton meilleur temps.
- **À plusieurs** : deux joueurs sur le même écran, coupé en deux. Avec deux manettes, une chacun ; avec une seule, le joueur 1 prend le clavier ; sans manette, le joueur 1 joue avec Z Q S D (Espace, E, F, R) et le joueur 2 avec les flèches et 0, 1, 2, 3 du pavé numérique.

- **En wifi** : jusqu'à quatre appareils sur le même réseau (PC, PC avec casque, Quest 3). L'un choisit « À PLUSIEURS », « WIFI : CRÉER UNE PARTIE » ; les autres « WIFI : REJOINDRE UNE PARTIE », et la partie apparaît toute seule. Si Windows demande une autorisation, accepte pour les réseaux privés. Tous doivent avoir la même version du jeu.

Les pièces ramassées et les bonnes places se dépensent au **garage** : couleurs, chapeaux, roues et klaxons.
Des tonneaux-canons sont cachés dans l'herbe de certains circuits : ce sont des raccourcis.
Dans le casque, le jeu demande au premier lancement quelles sensations tu veux. « Tout doux » garde l'horizon toujours droit, même dans les loopings.

| | |
|---|---|
| ![Course](docs/course.jpg) | ![Circuits](docs/circuits.jpg) |
| ![Tuyau](docs/tuyau.jpg) | ![Grand huit](docs/huit.jpg) |
| ![Bagarre](docs/bagarre.jpg) | ![Règles](docs/regles.jpg) |
| ![À deux](docs/duo.jpg) | ![Garage](docs/garage.jpg) |
| ![Pilotes](docs/pilote.jpg) | ![Podium](docs/podium.jpg) |

## Fabriquer le jeu soi-même

Godot 4.8. Les sons et les musiques ne sont pas dans le dépôt : `python tools/make_kart.py` les fabrique (numpy et scipy).
À chaque envoi sur `main`, GitHub fabrique les trois versions, joue un Grand Prix entier et plusieurs autres courses pour vérifier que tout marche, et met à jour la page « dernier ».

- `scripts/karts.gd` : la course (pilotage, rivaux, objets) ; `kart_pistes.gd` : les circuits et les coupes ; `kart_monde.gd` : les décors ; `kart_vivant.gd` : les pièges, la vague et le pont
- `scripts/garage.gd` : ce que les pièces débloquent ; `reseau.gd`, `kart_reflet.gd` : le jeu en wifi
- `scripts/jeu.gd`, `menus.gd`, `hud.gd`, `vitrine.gd` : l'enchaînement du jeu, les menus et l'affichage
- `tools/marque.py`, `tools/marque.gd` : le logo et les icônes ; `tools/essai.gd` : l'essai automatique
