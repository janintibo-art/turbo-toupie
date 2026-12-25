<p align="center"><img src="assets/marque/logo.png" alt="Turbo Toupie" width="640"></p>

Un jeu de karts en jouets : 14 circuits, 8 pilotes, 3 coupes, des dérapages, des turbos et des objets farfelus.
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
| Déraper | Garder Espace | Garder A | Garder la gâchette droite |
| Objet | E | Y | Gâchette gauche |
| Freiner | Flèche du bas | B | Stick vers le bas |
| Changer de vue | V | Select | Bouton B |
| Pause | Échap | Start | Bouton menu |

Le kart accélère tout seul. Tiens un dérapage puis relâche : les étincelles donnent un mini-turbo.

| | |
|---|---|
| ![Course](docs/course.jpg) | ![Circuits](docs/circuits.jpg) |
| ![Pilotes](docs/pilote.jpg) | ![Podium](docs/podium.jpg) |

## Fabriquer le jeu soi-même

Godot 4.8. Les sons et les musiques ne sont pas dans le dépôt : `python tools/make_kart.py` les fabrique (numpy et scipy).
À chaque envoi sur `main`, GitHub fabrique les trois versions, joue un Grand Prix entier pour vérifier que tout marche, et met à jour la page « dernier ».

- `scripts/karts.gd` : la course (pilotage, rivaux, objets) ; `kart_pistes.gd` : les circuits et les coupes ; `kart_monde.gd` : les décors
- `scripts/jeu.gd`, `menus.gd`, `hud.gd`, `vitrine.gd` : l'enchaînement du jeu, les menus et l'affichage
- `tools/marque.py`, `tools/marque.gd` : le logo et les icônes ; `tools/essai.gd` : l'essai automatique
